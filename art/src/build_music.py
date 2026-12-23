"""Makes the later music (race, deep, grand), the short stings and a few effects, into game/audio.
python3 art/src/build_music.py [names]   Needs numpy and ffmpeg. build_audio.py makes the rest."""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/audio/')
rng = np.random.default_rng(12)
T = lambda s: np.arange(int(s * SR)) / SR
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def lp(x, f):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (q / f) ** 4) ** .5, len(x))


def hp(x, f): return x - lp(x, f)
def noise(s): return rng.standard_normal(int(s * SR))


def save(name, x, peak, ogg):
    x = np.asarray(x); x = x / np.abs(x).max() * peak
    f = OUT + name + '.wav'
    with wave.open(f, 'wb') as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-c:a', 'libvorbis', '-q:a', '5', OUT + name + '.ogg'], check=True)
        os.remove(f)
    print(name, round(len(x) / SR, 1), 's')


class Tape:
    """A loop: anything played past the end comes round to the start."""
    def __init__(self, bpm, bars, tail=0.0):
        self.b = 60 / bpm
        self.n = int((bars * 4 * self.b + tail) * SR)
        self.x = np.zeros((self.n, 2)); self.wet = np.zeros((self.n, 2))

    def put(self, x, beat, left=1.0, right=1.0, wet=.3):
        i = (np.arange(len(x)) + int(beat * self.b * SR)) % self.n
        for k, g in enumerate((left, right)):
            np.add.at(self.x[:, k], i, x * g); np.add.at(self.wet[:, k], i, x * g * wet)

    def done(self, room=2.8, bright=3600):
        for k in (0, 1):
            t = T(room); ir = lp(noise(room), bright) * np.exp(-t * 6.0 / room); ir /= np.sqrt((ir ** 2).sum())
            self.x[:, k] += np.fft.irfft(np.fft.rfft(self.wet[:, k]) * np.fft.rfft(ir, self.n), self.n)
        return self.x


def strings(m, s, bright=1.0, rise=.5):
    t = T(s + .8); f = hz(m); x = np.zeros_like(t)
    for d in (-.007, -.003, .002, .006):
        w = 5.1 + rng.random()
        ph = 2 * np.pi * f * (1 + d) * t + .15 * np.sin(2 * np.pi * w * t + rng.random() * 6) * np.minimum(t, 1)
        for h in range(1, 9): x += np.sin(ph * h + rng.random() * 6) / h ** (2.5 - bright)
    return x * np.minimum(t / rise, 1) * np.minimum((s + .8 - t) / .8, 1) * .25


def brass(m, s, power=1.0):
    t = T(s + .25); f = hz(m); x = np.zeros_like(t); a = np.minimum(t / .07, 1)
    for d in (-.003, 0, .004):
        for h in range(1, 14): x += np.sin(2 * np.pi * f * (1 + d) * h * t + rng.random() * 6) / h * np.exp(-h * (.42 - .22 * power * a))
    return x * a * np.minimum((s + .25 - t) / .25, 1) * (.8 + .2 * np.exp(-t * 3)) * .33


def choir(m, s):
    t = T(s + 1.2); f = hz(m); x = np.zeros_like(t)
    for d in (-.008, -.002, .004, .009):
        ph = 2 * np.pi * f * (1 + d) * t + .02 * f / 5 * np.sin(2 * np.pi * (4.6 + rng.random()) * t)
        for h in range(1, 15):
            q = f * h
            form = np.exp(-((q - 620) / 180) ** 2) + .55 * np.exp(-((q - 1080) / 220) ** 2) + .18 * np.exp(-((q - 2600) / 420) ** 2) + .05
            x += np.sin(ph * h + rng.random() * 6) * form
    return x * np.minimum(t / .7, 1) * np.minimum((s + 1.2 - t) / 1.2, 1) * .2


def bell(m, s=4.0):
    t = T(s); f = hz(m)
    return sum(np.sin(2 * np.pi * f * r * t) * a * np.exp(-t * d) for r, a, d in ((1, 1, 1.1), (2.01, .5, 1.8), (2.76, .35, 2.6), (5.4, .12, 5), (8.9, .05, 9))) * np.minimum(t * 200, 1) * .5


def kick(low=44):
    t = T(.5)
    return np.tanh(3 * np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t * 22) + low) / SR) * np.exp(-t * 7) + hp(noise(.5), 2000) * np.exp(-t * 200))


def taiko(low=62):
    t = T(1.4)
    return np.tanh(2.6 * np.sin(2 * np.pi * np.cumsum(60 * np.exp(-t * 16) + low) / SR) * np.exp(-t * 3.6) + lp(noise(1.4), 420) * np.exp(-t * 14) * 3)


def snare():
    t = T(.3)
    return (hp(lp(noise(.3), 7500), 900) * np.exp(-t * 17) + np.sin(2 * np.pi * 196 * t) * np.exp(-t * 24)) * .6


def hat(d=80):
    t = T(.12)
    return hp(noise(.12), 8000) * np.exp(-t * d)


def synth(m, s, cut):
    t = T(s); f = hz(m)
    x = sum(np.sin(2 * np.pi * f * d * h * t + h) / h for h in range(1, 16) for d in (1, 1.006))
    return lp(x, cut) * np.minimum(t * 200, 1) * np.exp(-t * 3.2 / s) * .3


def race():
    p = Tape(132, 16)
    ch = [(38, (62, 65, 69)), (34, (62, 65, 70)), (41, (60, 65, 69)), (36, (60, 64, 67))]
    for i in range(16):
        root, c = ch[i // 2 % 4]; b0 = i * 4; full = i >= 4
        for k in range(16):
            n = root + (12 if k % 4 == 2 else 0)
            p.put(synth(n, .24, 500 + 230 * (i % 4) + 900 * (k % 4 == 2)) * .8, b0 + k * .25, wet=.05)
        for k in range(4):
            p.put(kick() * .75, b0 + k, wet=.03)
            p.put(hat(45) * .16, b0 + k + .5, .8, 1, .05)
            if full:
                p.put(hat() * .09, b0 + k + .25, 1, .6, .05); p.put(hat() * .09, b0 + k + .75, .6, 1, .05)
        if full:
            for k in (1, 3): p.put(snare() * .55, b0 + k, wet=.2)
        arp = [c[0], c[1], c[2], c[1] + 12, c[2], c[0] + 12, c[2], c[1]]
        for k in range(16):
            if (k * 5 + i) % 7 not in (2, 5):
                p.put(synth(arp[k % 8] + 12, .3, 2600) * .22, b0 + k * .25, .3 + .7 * (k % 2), 1 - .7 * (k % 2), .5)
        if i % 2 == 0:
            for k, m in enumerate(c): p.put(strings(m, 8 * p.b, 1.0, .3) * .16, b0, 1 - .2 * k, .6 + .2 * k, .5)
    for b, m, d in [(16, 81, 3), (19, 79, 1), (20, 77, 2), (22, 74, 2), (24, 77, 3), (27, 76, 1), (28, 72, 4), (48, 81, 3), (51, 82, 1), (52, 86, 4), (56, 84, 2), (58, 81, 2), (60, 79, 4)]:
        p.put(synth(m, d * p.b + .3, 3400) * .5, b, .9, 1, .7); p.put(strings(m, d * p.b, 1.3, .1) * .22, b, 1, .9, .6)
    save('music_race', np.tanh(p.done(1.8) * .8), .7, True)


def deep():
    p = Tape(60, 16)
    ch = [(38, (62, 65, 69, 76)), (38, (61, 65, 68, 75)), (34, (58, 65, 69, 74)), (33, (61, 64, 67, 70))]
    for i in range(4):
        root, c = ch[i]
        p.put(strings(root, 16.5, .15, 3) * .8, i * 16); p.put(strings(root - 12, 16.5, .4, 3) * .4, i * 16)
        for k, m in enumerate(c): p.put(choir(m, 9) * .15, i * 16 + 1.5 * k, 1 - .25 * k, .25 + .25 * k, 1.1)
        for b, m in ((2, c[3] + 12), (3, c[1] + 12), (7.5, c[2] + 12), (10, c[0] + 24), (11, c[3] + 12), (14.5, c[1] + 24)):
            p.put(bell(m) * .2, i * 16 + b + rng.random() * .05, .3 + rng.random() * .7, .3 + rng.random() * .7, 1.2)
        for b in (0, 8): p.put(taiko(46) * .28, i * 16 + b, wet=.9)
        for b in (0, .35, 4, 4.35, 8, 8.35, 12, 12.35):
            t = T(.4); p.put(np.sin(2 * np.pi * 48 * t) * np.exp(-t * 11) * np.minimum(t * 60, 1) * .3, i * 16 + b, wet=.1)
    save('music_deep', p.done(4.2, 2800), .6, True)


def grand():
    p = Tape(96, 16)
    ch = [(38, (57, 62, 65, 69)), (34, (58, 62, 65, 70)), (43, (58, 62, 67, 70)), (45, (57, 61, 64, 69)), (38, (57, 62, 65, 69)), (41, (57, 60, 65, 69)), (34, (58, 62, 65, 74)), (45, (57, 61, 64, 73))]
    even = ((0, 1), (.75, .5), (1.5, .8), (2.5, .9), (3, .5), (3.5, .7))
    odd = ((0, 1), (1, .5), (1.5, .9), (2.25, .5), (2.5, .9), (3, 1), (3.25, .7), (3.5, 1), (3.75, .8))
    for i in range(16):
        root, c = ch[i // 2]; b0 = i * 4
        if i % 2 == 0:
            for k, m in enumerate(c):
                p.put(choir(m + 12, 8 * p.b) * .2, b0, 1 - .2 * k, .4 + .2 * k, .8)
                p.put(strings(m, 8 * p.b, 1.2, .2) * .2, b0, .4 + .2 * k, 1 - .2 * k, .4)
            p.put(brass(root, 5 * p.b, 1.2) * .5, b0, wet=.35); p.put(brass(root + 7, 5 * p.b) * .25, b0, wet=.35)
        for k in range(8):
            t = T(.32); f = hz(root + 12 * (k in (3, 6)))
            low = lp(sum(np.sin(2 * np.pi * f * h * t) / h for h in range(1, 14)), 1500)
            p.put(low * np.minimum(t * 200, 1) * np.exp(-t * 10) * .42, b0 + k * .5, wet=.15)
        for b, a in (odd if i % 2 else even): p.put(taiko(58 + 14 * (b % 1 != 0)) * .5 * a, b0 + b, 1, .85, .35)
        for b in (1, 3): p.put(snare() * .35, b0 + b, wet=.5)
    first = ((0, 62, 3), (3, 65, 1), (4, 69, 4), (8, 70, 3), (11, 69, 1), (12, 65, 4), (16, 67, 3), (19, 70, 1), (20, 74, 4), (24, 73, 4), (28, 69, 4))
    second = ((0, 74, 3), (3, 72, 1), (4, 69, 4), (8, 72, 3), (11, 74, 1), (12, 77, 4), (16, 82, 3), (19, 81, 1), (20, 77, 4), (24, 76, 4), (28, 73, 4))
    for at, line in ((0, first), (32, second)):
        for b, m, d in line:
            p.put(brass(m, d * p.b, .9) * .34, at + b, .8, 1, .5); p.put(brass(m - 12, d * p.b, .8) * .22, at + b, 1, .8, .5)
    save('music_grand', np.tanh(p.done(3.0) * .62), .74, True)


def win():
    p = Tape(96, 1, 4.0)
    for b, ms, d in ((0, (62, 66, 69), .7), (.75, (62, 66, 69), .2), (1, (64, 67, 71), .9), (2, (66, 69, 74, 78), 3.5)):
        for m in ms:
            p.put(brass(m, d * p.b) * .3, b, wet=.5); p.put(strings(m + 12, d * p.b, 1.2, .05) * .2, b, wet=.6)
    for b in (0, .75, 1, 2): p.put(taiko() * .5, b, wet=.5)
    for k, m in enumerate((86, 90, 93, 98)): p.put(bell(m, 2.5) * .12, 2 + k * .16, .4 + .2 * k, 1 - .2 * k, .8)
    save('win', p.done(2.4), .6, True)


def lose():
    p = Tape(66, 1, 4.5)
    for b, ms, d in ((0, (62, 65, 69), 1), (1, (58, 62, 65), 1), (2, (57, 61, 64), 1.6), (3.6, (50, 57, 62), 2.6)):
        for m in ms: p.put(strings(m, d * p.b, .6, .2) * .3, b, wet=.7)
        p.put(strings(ms[0] - 12, d * p.b, .5, .1) * .3, b, wet=.4)
    p.put(taiko(44) * .5, 3.6, wet=.8)
    save('lose', p.done(3.4, 2400), .5, True)


def whiz():
    t = T(.42); f = 900 * np.exp(-((t - .12) * 5)) + 260; e = np.exp(-((t - .13) / .07) ** 2)
    save('whiz', (np.sin(2 * np.pi * np.cumsum(f) / SR) * .5 + hp(lp(noise(.42), 3800), 500) * .8) * e, .8, False)


def charge():
    t = T(1.2); u = (t / 1.2) ** 2.2
    save('charge', (np.sin(2 * np.pi * np.cumsum(180 + 900 * u) / SR) + .4 * np.sin(2 * np.pi * np.cumsum(270 + 1350 * u) / SR)) * (t / 1.2) ** 1.5 * np.minimum((1.2 - t) * 60, 1), .7, False)


def lance():
    t = T(1.1)
    x = np.sin(2 * np.pi * np.cumsum(2400 * np.exp(-t * 9) + 70) / SR) * 1.6 + lp(noise(1.1), 1500) * np.exp(-t * 9) * 2
    save('lance', np.tanh(x * np.exp(-t * 5) * np.minimum(t * 700, 1) * 1.6), .85, False)


def down():
    t = T(.22)
    x = np.sin(2 * np.pi * np.cumsum(320 * np.exp(-t * 18) + 90) / SR) * 2 + np.sin(2 * np.pi * 1760 * t) * .4 * np.exp(-t * 26)
    save('down', np.tanh(x * np.exp(-t * 15) * np.minimum(t * 900, 1)), .8, False)


def drift():
    """For flying without a reason: slow chords, a few bells, a voice now and then."""
    p = Tape(54, 24)
    ch = [(38, (57, 62, 66, 73)), (43, (59, 62, 66, 74)), (35, (57, 62, 66, 71)), (40, (59, 62, 67, 71)), (43, (57, 62, 66, 74)), (45, (59, 62, 64, 73))]
    for i, (root, c) in enumerate(ch):
        b0 = i * 16
        p.put(strings(root, 17.5, .2, 4) * .5, b0, wet=.6); p.put(strings(root + 12, 17, .35, 4) * .22, b0, .7, 1, .6)
        for k, m in enumerate(c):
            p.put(strings(m, 15, .55, 3.5) * .15, b0 + k * .5, 1 - .22 * k, .34 + .22 * k, .9)
        for k in range(14):
            if rng.random() < .55:
                m = c[rng.integers(4)] + 12 * int(rng.integers(1, 3)); a = .3 + .7 * rng.random()
                p.put(bell(m, 5) * .11 * a, b0 + k + rng.choice((0, .5)), rng.random() * .7 + .3, rng.random() * .7 + .3, 1.5)
    for b, m, d in ((8, 78, 5), (13, 76, 3), (16, 74, 9), (40, 81, 4), (44, 78, 4), (48, 79, 8), (72, 74, 4), (76, 78, 3), (79, 76, 9)):
        p.put(choir(m, d * p.b) * .13, b, .9, 1, 1.3); p.put(strings(m - 12, d * p.b, .8, .8) * .12, b, 1, .8, 1)
    save('music_drift', p.done(5.0, 3000), .55, True)


def song():
    """Something very large, saying hello."""
    t = T(5.5); x = np.zeros_like(t)
    for at, a, b, d, g in ((0, 105, 160, 1.9, 1), (1.7, 160, 118, 1.5, .8), (3.0, 118, 236, 1.6, .9)):
        u = np.clip((t - at) / d, 0, 1); f = a + (b - a) * u ** 1.6 + 3 * np.sin(2 * np.pi * 4.2 * t)
        e = np.sin(np.pi * u) ** .8 * g; ph = 2 * np.pi * np.cumsum(f) / SR
        x += e * (np.sin(ph) + .5 * np.sin(2 * ph) * u + .28 * np.sin(3.01 * ph) + .12 * np.sin(5.02 * ph))
    t2 = T(2.2); ir = lp(noise(2.2), 1400) * np.exp(-t2 * 2.4); ir /= np.sqrt((ir ** 2).sum())
    y = np.convolve(x, ir[::1])[:len(x)] if len(x) < 1 else np.fft.irfft(np.fft.rfft(x, 2 * len(x)) * np.fft.rfft(ir, 2 * len(x)))[:len(x)]
    save('song', (x * .6 + y * 1.1) * np.minimum((5.5 - t) * 3, 1), .8, False)


def ping():
    t = T(.9)
    save('ping', sum(np.sin(2 * np.pi * f * t) * a * np.exp(-t * d) for f, a, d in ((1318, 1, 7), (1976, .5, 9), (2637, .3, 12))) * np.minimum(t * 300, 1), .6, False)


def flare():
    t = T(3.2); u = t / 3.2
    x = lp(noise(3.2), 700) * 3 * np.sin(np.pi * np.minimum(u * 1.4, 1)) + np.sin(2 * np.pi * np.cumsum(40 + 70 * u) / SR) * .8 + hp(noise(3.2), 5000) * .12 * u
    save('flare', np.tanh(x * np.minimum(t * 2, 1) * np.minimum((3.2 - t) * 2, 1)), .8, False)


def zap():
    t = T(.35)
    x = np.sin(2 * np.pi * np.cumsum(90 + 1500 * np.abs(np.sin(2 * np.pi * 31 * t)) * np.exp(-t * 6)) / SR) + hp(noise(.35), 2500) * (rng.random(len(t)) > .6) * .9
    save('zap', np.tanh(x * 1.5 * np.exp(-t * 9) * np.minimum(t * 900, 1)), .8, False)


def sea():
    """Over the clouds: a slow swing in three, low strings that breathe, and a tune that wants to be hummed."""
    p = Tape(66, 24)
    ch = [(41, (60, 65, 69, 72)), (38, (62, 65, 69, 74)), (46, (58, 65, 70, 74)), (36, (60, 64, 67, 72)), (41, (60, 65, 69, 72)), (34, (58, 62, 65, 70)), (43, (58, 62, 67, 70)), (36, (58, 64, 67, 70))]
    for i, (root, c) in enumerate(ch):
        b0 = i * 12
        for k in range(4): # one breath to the bar
            p.put(strings(root, 3.4, .3, .9) * (.42 if k % 2 == 0 else .26), b0 + k * 3, wet=.7)
        p.put(strings(root + 12, 12.5, .3, 3) * .2, b0, .6, 1, .7)
        for k, m in enumerate(c): p.put(strings(m, 11.5, .5, 2.5) * .13, b0 + k * .25, 1 - .2 * k, .4 + .2 * k, .9)
        for k in range(8):
            m = c[(k * 3) % 4] + 12; p.put(bell(m, 3) * .07 * (.6 + .4 * rng.random()), b0 + k * 1.5, .4 + .5 * (k % 2), .9 - .5 * (k % 2), 1.3)
    tune = ((12, 72, 3), (15, 77, 4.5), (19.5, 76, 1.5), (21, 74, 3), (24, 70, 4.5), (28.5, 72, 1.5), (30, 74, 6), (36, 72, 3), (39, 67, 6), (48, 72, 3), (51, 77, 4.5), (55.5, 79, 1.5), (57, 81, 3), (60, 82, 4.5), (64.5, 81, 1.5), (66, 77, 6), (72, 79, 3), (75, 74, 3), (78, 70, 6), (84, 72, 9))
    for b, m, d in tune:
        p.put(choir(m, d * p.b * 1.05) * .15, b, .9, 1, 1.3); p.put(strings(m - 12, d * p.b * 1.05, .8, .5) * .13, b, 1, .8, 1)
    save('music_sea', p.done(5.0, 3400), .55, True)


def rise():
    """Help comes from below. Starts as one held note, and ends with everybody."""
    p = Tape(76, 28)
    ch = [(38, (62, 66, 69)), (38, (62, 66, 69)), (43, (62, 67, 71)), (45, (61, 64, 69)), (47, (62, 66, 71)), (43, (62, 67, 71)), (38, (62, 66, 69)), (45, (64, 69, 73)), (43, (62, 67, 71)), (45, (61, 64, 69)), (42, (61, 66, 69)), (47, (62, 66, 71)), (43, (62, 67, 71)), (45, (64, 69, 73))]
    for i, (root, c) in enumerate(ch):
        b0 = i * 8; g = .35 + .65 * min(1, i / 5)
        p.put(strings(root, 7.2, .4, 1.2) * .55 * g, b0, wet=.6); p.put(strings(root - 12, 7.2, .25, 1.5) * .4 * g, b0, wet=.4)
        for k, m in enumerate(c):
            p.put(strings(m, 7, .7, 1.4) * .2 * g, b0, 1 - .2 * k, .5 + .2 * k, .9); p.put(choir(m + (12 if i > 7 else 0), 7) * .1 * g, b0, .7, .7, 1.2)
            if i > 3: p.put(brass(m - 12, 6.6, .5 + .4 * g) * .12 * g, b0, .6 + .2 * k, 1 - .2 * k, .7)
        for k in range(16):
            m = c[k % 3] + 12 * (1 + (k // 3) % 2); p.put(bell(m, 2.5) * .06 * g, b0 + k * .5, rng.random() * .6 + .4, rng.random() * .6 + .4, 1.2)
        if i > 1:
            for q, a in ((0, 1), (3, .5), (4, .8), (6, .5), (7, .6)): p.put(taiko() * .34 * a * g, b0 + q, wet=.5)
    for b, m, d in ((16, 74, 4), (20, 78, 4), (24, 76, 6), (30, 74, 2), (32, 78, 4), (36, 81, 4), (40, 79, 6), (46, 78, 2), (48, 78, 4), (52, 74, 4), (56, 76, 8), (64, 79, 4), (68, 83, 4), (72, 81, 6), (78, 79, 2), (80, 78, 4), (84, 81, 4), (88, 86, 8), (96, 83, 4), (100, 79, 4), (104, 81, 8)):
        g = min(1, .5 + b / 90); p.put(strings(m, d * p.b, 1.0, .4) * .2 * g, b, 1, .85, .9); p.put(choir(m, d * p.b) * .15 * g, b, .85, 1, 1.2)
        if b >= 48: p.put(brass(m - 12, d * p.b, .8) * .16 * g, b, .8, .8, .8)
    save('music_rise', p.done(4.0, 5200), .6, True)


def well():
    """The Long Fall: one tune at three speeds at once, quick bells above, strings in the middle, and the same notes so slow below that they are only a hum."""
    p = Tape(84, 32)
    notes = (62, 69, 65, 72, 70, 67, 69, 64) # the tune
    ch = [(38, (62, 65, 69)), (41, (60, 65, 69)), (34, (58, 62, 65)), (36, (60, 64, 67)), (38, (62, 65, 69)), (43, (58, 62, 67)), (33, (57, 61, 64)), (38, (62, 65, 69))]
    for i, (root, c) in enumerate(ch):
        b0 = i * 16; s = 16 * p.b
        p.put(strings(root, s, .35, 2.5) * .42, b0, wet=.7); p.put(strings(root - 12, s, .2, 3) * .3, b0, wet=.5)
        for k, m in enumerate(c):
            p.put(strings(m, s, .5, 3.5) * .13, b0, 1 - .3 * k, .4 + .3 * k, 1); p.put(choir(m, s) * .06, b0, .5 + .2 * k, .9 - .2 * k, 1.4)
        for k in range(8): p.put(taiko() * (.15 if k % 4 else .28), b0 + k * 2, wet=.8)
        for k in range(32): # the quick one, bent to the chord
            n = min((m + o for m in c for o in (12, 24)), key=lambda q: abs(q - notes[k % 8] - 12))
            p.put(bell(n, 1.6) * .075 * (1 if k % 8 == 0 else .55 + .3 * rng.random()), b0 + k * .5, .5 + .45 * np.sin(k * .7), .5 - .45 * np.sin(k * .7), 1.2)
    for r in range(2): # the same at a quarter of the speed
        for k, m in enumerate(notes):
            b = r * 64 + 16 + k * 4
            if b < 128:
                p.put(strings(m, 4 * p.b, 1.0, .5) * .2, b, .9, 1, 1); p.put(choir(m + (12 if r else 0), 4 * p.b) * .13, b, 1, .85, 1.3)
    save('music_well', p.done(5.0, 3800), .55, True)


ALL = dict(well=well, sea=sea, rise=rise, zap=zap, drift=drift, song=song, ping=ping, flare=flare, race=race, deep=deep, grand=grand, win=win, lose=lose, whiz=whiz, charge=charge, lance=lance, down=down)
if __name__ == '__main__':
    for name in sys.argv[1:] or ALL:
        ALL[name]()
