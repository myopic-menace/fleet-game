extends Node
## All sound: quick effects, sounds out in space, the engine, and music that changes with what is going on.

const NAMES := ["alarm", "beacon", "boom", "boost", "charge", "click", "dart", "deny", "down", "explode", "flare", "hull_hit", "jump", "lance", "laser", "laser_far", "lock", "ping", "radio", "shield_hit", "song", "thud", "tick", "warn", "whiz", "hammer", "zap", "honk"]
## Loudness of each piece of music. They are set so that all of them sound equally loud.
const MOODS := {"calm": -7.0, "battle": -8.0, "race": -9.0, "deep": -5.0, "drift": -6.0, "sea": -5.0, "well": -6.0, "rise": -5.0, "grand": -7.0,
	"theme": -4.0, "tea": -3.0, "calm2": -6.0, "calm3": -6.5, "battle2": -5.3, "battle3": -5.1, "battle4": -7.0, "battle5": -6.2, "race2": -7.8, "deep2": -3.0, "grand2": -5.4, "grove": -5.8, "leaves": -5.4, "battle6": -4.5, "calm4": -6.6, "tea2": -5.8, "tail": -6.1}
## Moods with several tunes take turns, so that no two flights in a row sound the same.
const TURNS := {"calm": ["calm", "calm2", "calm3", "calm4"], "battle": ["battle", "battle2", "battle3", "battle5", "battle4", "battle6"], "tea": ["tea", "tea2"], "race": ["race", "race2"], "deep": ["deep", "deep2"], "grand": ["grand", "grand2"]}
var _turn := {}
var _clips := {}
var _flat: Array[AudioStreamPlayer] = []
var _far: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var _engine: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _burn: AudioStreamPlayer
var _tunes := {}
var _sting: AudioStreamPlayer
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
	_rain = _loop("rain", "Effects")
	for m: String in TURNS:
		_turn[m] = randi() % TURNS[m].size()
	_sting = AudioStreamPlayer.new()
	_sting.bus = "Music"
	add_child(_sting)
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
func speak(who: String, line: String, pitch := 1.0) -> float:
	var path := "res://voices/%s.ogg" % (who + "|" + line).md5_text().substr(0, 12)
	if who == "" or not ResourceLoader.exists(path):
		return 0.0
	if _mute:
		return (load(path) as AudioStream).get_length()
	_voice.stream_paused = false
	_voice.pitch_scale = pitch
	_voice.stream = load(path)
	_voice.play()
	return _voice.stream.get_length() / pitch

## Somebody stops in the middle of a word while the flight is paused, and then goes on.
func hold(on: bool) -> void:
	_voice.stream_paused = on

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

## How hard it rains, 0 to 1.
func rain(much: float) -> void:
	if _mute:
		return
	if much <= 0.01:
		_rain.stop()
		return
	if not _rain.playing:
		_rain.play()
	_rain.volume_db = lerpf(-34.0, -13.0, sqrt(much))

func quiet() -> void:
	_rain.stop()
	_engine.stop()
	_voice.stop()
	_burn.stop()

func music(mood: String) -> void:
	if _mute:
		return
	_mood = _pick(mood)
	if _mood == "":
		return
	if not _tunes.has(_mood):
		_tunes[_mood] = _loop("music_" + _mood, "Music")
	if not _tunes[_mood].playing or _tunes[_mood].volume_db < -45.0:
		_tunes[_mood].play()

## The next tune for a mood. One that can still be heard goes on instead.
func _pick(mood: String) -> String:
	if not TURNS.has(mood):
		return mood
	var all: Array = TURNS[mood]
	if _mood in all:
		return _mood
	for m: String in all:
		if _tunes.has(m) and _tunes[m].playing and _tunes[m].volume_db > -45.0:
			return m
	_turn[mood] = (_turn[mood] + 1) % all.size()
	return all[_turn[mood]]

## A short piece for winning or losing. The music makes room for it.
func sting(n: String) -> void:
	if _mute:
		return
	music("")
	_sting.stream = load("res://audio/%s.ogg" % n)
	_sting.volume_db = -3.0
	_sting.play()

func _process(dt: float) -> void:
	_voice.stream_paused = get_tree().paused
	# the music and the engine step back while someone talks
	_duck = move_toward(_duck, 1.0 if _voice.playing and not get_tree().paused else 0.0, dt * 4.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(Settings.data.music, 0.0001)) - 7.0 * _duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), -4.0 * _duck)
	for m: String in _tunes:
		var p: AudioStreamPlayer = _tunes[m]
		var on := m == _mood
		p.volume_db = move_toward(p.volume_db, MOODS[m] if on else -60.0, dt * (60.0 if on and p.volume_db < -30.0 else 24.0 if on else 16.0))
		if not on and p.volume_db <= -59.0 and p.playing:
			p.stop()
	if get_tree().paused:
		_engine.volume_db = -60.0
		_burn.volume_db = -60.0
