"""Speaks every line in the game into game/voices, one small file per line.

    python art/src/build_voices.py FOLDER_WITH_KOKORO [--all]

Lines come from say("Name", "words") in the game's scripts and from art/voice/*.json.
A real recording always wins: put NAME/words.wav files through art/src/add_recordings.py and
they are listed in art/voice/recorded.txt, which this script leaves alone.
The voice maker is Kokoro 82M (Apache 2.0): kokoro-v1.0.onnx and voices-v1.0.bin from
github.com/thewh1teagle/kokoro-onnx, release model-files-v1.0. Needs kokoro-onnx, soundfile and ffmpeg.
"""
import glob, hashlib, json, os, re, subprocess, sys, tempfile
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..')
OUT = os.path.join(ROOT, 'game/voices')
# voice, or two voices mixed by share; speed
CAST = {
    'Captain Adeyemi': ({'bm_george': 1.0}, 0.94),
    'Ines': ({'bf_emma': 0.6, 'af_heart': 0.4}, 1.1),
    'Tobin': ({'am_puck': 0.7, 'bm_fable': 0.3}, 1.12),
    'Raider leader': ({'am_onyx': 0.6, 'bm_lewis': 0.4}, 0.9),
    'Rook': ({'am_onyx': 0.6, 'bm_lewis': 0.4}, 0.95),
    'Wick': ({'af_nicole': 0.25, 'am_echo': 0.75}, 1.1),
    'Sefa': ({'af_kore': 0.7, 'bf_isabella': 0.3}, 0.98),
    'Pell': ({'af_heart': 0.45, 'am_puck': 0.55}, 1.12),
    'Commodore Aune': ({'bf_emma': 0.8, 'af_sarah': 0.2}, 0.9),
    'Juniper Vale': ({'bf_isabella': 0.65, 'af_bella': 0.35}, 1.04),
    'Otto Brine': ({'bm_lewis': 0.6, 'am_puck': 0.4}, 0.98),
    'Bo': ({'am_michael': 0.7, 'bm_lewis': 0.3}, 0.98),
    'Halla': ({'af_kore': 0.35, 'af_aoede': 0.65}, 1.08),
    'Mayor Strand': ({'bm_daniel': 0.45, 'bf_emma': 0.55}, 0.92),
    'Hanne Rolfe': ({'af_bella': 0.6, 'bf_emma': 0.4}, 1.08),
    'Casimir Thorn': ({'bm_fable': 0.55, 'bm_george': 0.45}, 0.86),
    'Nell': ({'af_sky': 0.8, 'af_jessica': 0.2}, 1.1),
    'Hob Marrow': ({'am_santa': 0.35, 'bm_lewis': 0.65}, 1.0),
    'Doctor Lund': ({'bm_daniel': 0.5, 'am_liam': 0.5}, 1.08),
    'Matron Vane': ({'bf_alice': 0.7, 'bf_isabella': 0.3}, 0.95),
    'Captain Brandt': ({'bf_alice': 0.55, 'af_kore': 0.45}, 0.97),
    'Doctor Sayer': ({'af_sarah': 0.6, 'bf_emma': 0.4}, 0.96),
    'Wim': ({'af_sky': 0.6, 'am_puck': 0.4}, 1.16),
    'Moss': ({'bf_lily': 0.35, 'am_adam': 0.65}, 0.94),
    'Linnet': ({'bf_alice': 0.45, 'af_nova': 0.3, 'bf_lily': 0.25}, 1.06),
    'Ember': ({'af_sky': 0.5, 'bf_lily': 0.5}, 1.1),
    'Hesper': ({'bf_isabella': 0.45, 'bf_emma': 0.55}, 0.86),
    'Dita': ({'af_kore': 0.45, 'bf_alice': 0.55}, 1.08),
    'Perrin': ({'af_nova': 0.6, 'af_kore': 0.4}, 1.06),
    'Pim': ({'am_puck': 0.55, 'af_sky': 0.45}, 1.12),
    'The Auctioneer': ({'bm_fable': 0.65, 'am_eric': 0.35}, 1.12),
    'Marlow': ({'bf_alice': 0.5, 'af_nova': 0.5}, 0.98),
    'Crumb': ({'am_liam': 0.7, 'am_puck': 0.3}, 1.18),
    'Gran Tulip': ({'bf_lily': 0.6, 'bf_emma': 0.4}, 0.86),
    'The Weather': ({'bm_daniel': 0.8, 'bm_george': 0.2}, 1.0),
    'Left': ({'af_river': 1.0}, 1.1),
    'Right': ({'af_jessica': 1.0}, 1.12),
    'Old Barnaby': ({'bm_lewis': 0.8, 'am_santa': 0.2}, 0.9),
    'Professor Quill': ({'bm_fable': 0.8, 'bm_daniel': 0.2}, 0.92),
    'Miss Ottoline': ({'bf_isabella': 0.8, 'bf_alice': 0.2}, 0.93),
    'Nobody': ({'af_nicole': 0.8, 'am_echo': 0.2}, 0.95),
    'Magnus the Enormous': ({'am_fenrir': 0.7, 'am_onyx': 0.3}, 1.0),
    'Captain Dread': ({'bm_fable': 0.45, 'am_onyx': 0.55}, 1.04),
    'The Duchess': ({'bf_isabella': 0.5, 'bf_emma': 0.5}, 0.9),
    'Sprocket': ({'am_eric': 0.6, 'am_puck': 0.4}, 1.2),
    'Mister Teeth': ({'bm_daniel': 0.6, 'am_echo': 0.4}, 0.93),
    'Vesper': ({'af_nicole': 0.6, 'bm_lewis': 0.4}, 0.9),
    'Big Agnes': ({'bf_lily': 0.4, 'af_bella': 0.6}, 1.06),
    'Zero': ({'af_nova': 0.55, 'am_liam': 0.45}, 1.08),
    'The Understudy': ({'am_echo': 0.5, 'bm_george': 0.5}, 1.0),
    'The Lamplighter': ({'bf_lily': 0.5, 'bm_daniel': 0.5}, 0.76),
}


def key(who, line):
    return hashlib.md5((who + '|' + line).encode()).hexdigest()[:12]


def lines():
    found = {}
    for path in sorted(glob.glob(os.path.join(ROOT, 'game/*.gd'))):
        for who, line in re.findall(r'say\("([^"]+)", "([^"]+)"', open(path).read()):
            found[key(who, line)] = (who, line)
        for who, line in re.findall(r'(?:\[|tell\()"([^"]+)", "([^"]+)"', open(path).read()):
            if who in CAST:
                found[key(who, line)] = (who, line)
    for path in sorted(glob.glob(os.path.join(ROOT, 'art/voice/*.json'))):
        for who, said in json.load(open(path)).items():
            for line in said:
                found[key(who, line)] = (who, line)
    # the story: every ["Name", "words"] pair, wherever it stands
    def walk(x):
        if isinstance(x, dict):
            for y in x.values():
                walk(y)
        elif isinstance(x, list):
            if len(x) == 2 and all(isinstance(y, str) for y in x) and x[0] in CAST:
                found[key(*x)] = tuple(x)
            else:
                for y in x:
                    walk(y)
    walk(json.load(open(os.path.join(ROOT, 'game/story-SPOILERS.json'))))
    for place in json.load(open(os.path.join(ROOT, 'game/cards-SPOILERS.json'))).values():
        for line in place['cards']:
            found[key(place['who'], line)] = (place['who'], line)
    board = json.load(open(os.path.join(ROOT, 'game/board-SPOILERS.json')))
    for who, p in board['people'].items():
        for job in p['tale']:
            for k in ('text', 'call', 'done'):
                found[key(who, job[k])] = (who, job[k])
    for job in board['more']:
        for k in ('text', 'call', 'done'):
            found[key(job['who'], job[k])] = (job['who'], job[k])
    walk(json.load(open(os.path.join(ROOT, 'game/rivals-SPOILERS.json'))))
    walk(json.load(open(os.path.join(ROOT, 'game/sights-SPOILERS.json'))))
    for foe in json.load(open(os.path.join(ROOT, 'game/grudges-SPOILERS.json'))):
        for said in foe['says'].values():
            for line in said:
                found[key(foe['name'], line)] = (foe['name'], line)
    return found


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    from kokoro_onnx import Kokoro
    import soundfile
    engine = Kokoro(os.path.join(sys.argv[1], 'kokoro-v1.0.onnx'), os.path.join(sys.argv[1], 'voices-v1.0.bin'))
    listed = os.path.join(ROOT, 'art/voice/recorded.txt')
    recorded = set(open(listed).read().split()) if os.path.exists(listed) else set()
    os.makedirs(OUT, exist_ok=True)
    want = lines()
    for old in glob.glob(OUT + '/*.ogg'):
        name = os.path.basename(old)[:-4]
        if name not in want and name not in recorded:
            os.remove(old)
    made = 0
    for name, (who, line) in want.items():
        path = os.path.join(OUT, name + '.ogg')
        if name in recorded or (os.path.exists(path) and '--all' not in sys.argv):
            continue
        mix, speed = CAST[who]
        style = sum(engine.get_voice_style(v) * share for v, share in mix.items())
        british = max(mix, key=mix.get)[0] == 'b'
        sound, rate = engine.create(line, voice=style.astype(np.float32), speed=speed, lang='en-gb' if british else 'en-us')
        with tempfile.NamedTemporaryFile(suffix='.wav') as t:
            soundfile.write(t.name, sound, rate)
            radio(t.name, path)
        made += 1
    print(made, 'made,', len(want), 'lines in all')


def radio(src, path):
    """The sound of a ship's radio: narrow, close and a little rough."""
    chain = ('silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,'
             'highpass=f=240,lowpass=f=4600,equalizer=f=1900:t=q:w=1:g=4,acompressor=threshold=0.09:ratio=4:attack=4:release=90:makeup=3,'
             'asoftclip=type=tanh:threshold=0.8,loudnorm=I=-17:TP=-2,aresample=24000')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', src, '-af', chain, '-ac', '1', '-c:a', 'libvorbis', '-q:a', '4', path], check=True)


if __name__ == '__main__':
    main()
