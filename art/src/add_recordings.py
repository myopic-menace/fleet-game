"""Cuts one long recording into lines and puts them in the game in place of the made voice.

    python art/src/add_recordings.py "Ines" ines.wav [art/voice/calls.json]

The recording holds the person's lines in the file's order with a short pause between them.
It stops without changing anything when the number of pieces and lines differ. Needs numpy, soundfile and ffmpeg.
"""
import json, os, subprocess, sys, tempfile
import numpy as np, soundfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_voices import OUT, ROOT, key, radio


def pieces(sound, rate, count):
    step = rate // 100
    loud = np.array([np.sqrt(np.mean(sound[i:i + step] ** 2)) for i in range(0, len(sound) - step, step)])
    on = loud > loud.max() * 0.03
    # try pauses from long to short until the count fits
    for gap in range(150, 20, -2):
        runs, quiet, start = [], gap, None
        for i, o in enumerate(on):
            if o:
                if start is None:
                    start = i
                quiet = 0
                end = i
            else:
                quiet += 1
                if start is not None and quiet >= gap:
                    runs.append((start, end)); start = None
        if start is not None:
            runs.append((start, end))
        if len(runs) == count:
            return [sound[max(0, (a - 8) * step):(b + 12) * step] for a, b in runs]
    return None


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    who, src = sys.argv[1:3]
    said = json.load(open(sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, 'art/voice/calls.json')))[who]
    sound, rate = soundfile.read(src)
    if sound.ndim > 1:
        sound = sound.mean(axis=1)
    for count in range(len(said), 0, -1): # lines added since the recording come last
        cut = pieces(sound, rate, count)
        if cut:
            break
    else:
        sys.exit('No pauses found')
    print(count, 'of', len(said), 'lines found. Listen before you commit.')
    if count < 15:
        sys.exit('Too few pieces for this person, so nothing was changed')
    with open(os.path.join(ROOT, 'art/voice/recorded.txt'), 'a') as listed:
        for line, part in zip(said, cut):
            with tempfile.NamedTemporaryFile(suffix='.wav') as t:
                soundfile.write(t.name, part, rate)
                radio(t.name, os.path.join(OUT, key(who, line) + '.ogg'))
            listed.write(key(who, line) + '\n')


if __name__ == '__main__':
    main()
