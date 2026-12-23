extends Node
## All sound: quick effects, sounds out in space, the engine, and music that crosses between calm and battle.

const NAMES := ["alarm", "beacon", "boom", "boost", "click", "dart", "deny", "explode", "hull_hit", "jump", "laser", "laser_far", "lock", "radio", "shield_hit", "thud", "tick", "warn"]
var _clips := {}
var _flat: Array[AudioStreamPlayer] = []
var _far: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _engine: AudioStreamPlayer
var _burn: AudioStreamPlayer
var _calm: AudioStreamPlayer
var _fight: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _duck := 0.0
var _mood := ""
var _burning := false
## Test runs fly many times faster than life. Godot's sound mixer frees volume settings after two frames, and
## at that speed two frames can pass while it is still reading them, which crashes. So test runs make no sound.
var _mute := DisplayServer.get_name() == "headless"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in NAMES:
		_clips[n] = load("res://audio/%s.wav" % n)
	for b in ["Music", "Effects", "Voices"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for k in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_flat.append(p)
	for k in 18:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.unit_size = 90.0
		p.max_distance = 2600.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_far.append(p)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voices"
	add_child(_voice)
	_engine = _loop("engine", "Effects")
	_burn = _loop("burn", "Effects")
	_calm = _loop("music_calm", "Music")
	_fight = _loop("music_battle", "Music")
	Settings.changed.connect(_levels)
	_levels()

func _loop(n: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
	s.loop = true
	p.stream = s
	p.bus = bus
	p.volume_db = -60.0
	add_child(p)
	return p

func _levels() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.data.volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(Settings.data.music, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voices"), linear_to_db(maxf(Settings.data.voices, 0.0001)))

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if _mute:
		return
	_i = (_i + 1) % _flat.size()
	var p := _flat[_i]
	p.stream = _clips[n]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

## Speaks a line if there is a recording of it. Returns its length in seconds, or 0.
func speak(who: String, line: String) -> float:
	var path := "res://voices/%s.ogg" % (who + "|" + line).md5_text().substr(0, 12)
	if who == "" or not ResourceLoader.exists(path):
		return 0.0
	if _mute:
		return (load(path) as AudioStream).get_length()
	_voice.stream = load(path)
	_voice.play()
	return _voice.stream.get_length()

func hush() -> void:
	_voice.stop()

func at(n: String, where: Vector3, db := 0.0, pitch := 1.0) -> void:
	if _mute:
		return
	_j = (_j + 1) % _far.size()
	var p := _far[_j]
	p.stream = _clips[n]
	p.global_position = where
	p.volume_db = db + 6.0
	p.pitch_scale = pitch
	p.play()

## power 0 to 1; silence with quiet()
func engine(power: float, boosting: bool) -> void:
	if _mute:
		return
	if not _engine.playing:
		_engine.play()
		_burn.play()
	_engine.volume_db = lerpf(-30.0, -15.0, power)
	_engine.pitch_scale = 0.7 + power * 0.9
	_burn.volume_db = lerpf(_burn.volume_db, -12.0 if boosting else -50.0, 0.08)
	if boosting and not _burning:
		play("boost", -10.0)
	_burning = boosting

func quiet() -> void:
	_engine.stop()
	_voice.stop()
	_burn.stop()

func music(mood: String) -> void:
	if _mute:
		return
	if mood != "" and not _calm.playing: # both run together, so they stay in step
		_calm.play()
		_fight.play()
	_mood = mood

func _process(dt: float) -> void:
	_voice.stream_paused = get_tree().paused
	# the music and the engine step back while someone talks
	_duck = move_toward(_duck, 1.0 if _voice.playing and not get_tree().paused else 0.0, dt * 4.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(Settings.data.music, 0.0001)) - 7.0 * _duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), -4.0 * _duck)
	_calm.volume_db = move_toward(_calm.volume_db, -7.0 if _mood == "calm" else -60.0, dt * (22.0 if _mood == "calm" else 14.0))
	_fight.volume_db = move_toward(_fight.volume_db, -8.0 if _mood == "battle" else -60.0, dt * (30.0 if _mood == "battle" else 14.0))
	if get_tree().paused:
		_engine.volume_db = -60.0
		_burn.volume_db = -60.0
