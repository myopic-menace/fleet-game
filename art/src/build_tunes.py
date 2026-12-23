"""More music, so that no tune has to carry the whole game: python3 art/src/build_tunes.py [names]
One melody (THEME) comes back in most of them, in other clothes."""
import sys
import build_music as M
from build_music import *

THEME = ((0, 0, 3), (3, 4, 1), (4, 7, 4), (8, 9, 3), (11, 7, 1), (12, 4, 4), (16, 2, 3), (19, 4, 1), (20, 7, 4), (24, 5, 3), (27, 4, 1), (28, 2, 4)) # beat, steps of the scale above the root in half notes, length
MAJOR = {0: 0, 2: 2, 4: 4, 5: 5, 7: 7, 9: 9, 11: 11, 12: 12, 14: 14, 16: 16}
MINOR = {0: 0, 2: 2, 4: 3, 5: 5, 7: 7, 9: 8, 11: 10, 12: 12, 14: 14, 16: 15}


def pluck(m, s=2.2, soft=.5):
    """a string, picked"""
    f = hz(m); n = int(s * SR); t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * f * h * (1 + .00012 * h * h) * t) * np.sin(np.pi * h * .19) / h ** (1 + soft) * np.exp(-t * (1.1 + .55 * h * (1 + soft))) for h in range(1, 14))
    return x * np.minimum(t * 500, 1) * np.minimum((s - t) * 8, 1) * .7


def keys(m, s, hard=.5):
    """an old electric piano"""
    t = T(s + .5); f = hz(m)
    e = np.exp(-t * (.7 + .012 * (m - 48)))
    x = np.sin(2 * np.pi * f * t + (1.1 * hard + .25) * np.exp(-t * 3.2) * np.sin(2 * np.pi * f * t)) + .22 * hard * np.sin(2 * np.pi * f * 14 * t) * np.exp(-t * 16)
    return x * e * np.minimum(t * 300, 1) * np.minimum((s + .5 - t) / .5, 1) * (1 + .12 * np.sin(2 * np.pi * 4.6 * t)) * .45


def bow(m, s=.22, a=1.0):
    """short strings, the bow bouncing"""
    t = T(s + .12); f = hz(m); x = np.zeros_like(t)
    for d in (-.006, -.002, .003, .007):
        for h in range(1, 12): x += np.sin(2 * np.pi * f * (1 + d) * h * t + rng.random() * 6) / h ** 1.15
    return (x + hp(noise(s + .12), 2500) * .6 * np.exp(-t * 60)) * np.minimum(t * 140, 1) * np.exp(-t * 2.2 / s) * np.minimum((s + .12 - t) * 20, 1) * .2 * a


def horn(m, s, a=1.0):
    t = T(s + .35); f = hz(m); x = np.zeros_like(t); v = np.minimum(t / .5, 1) * .0035 * np.sin(2 * np.pi * 5.1 * t)
    for d in (-.002, .003):
        ph = 2 * np.pi * np.cumsum(f * (1 + d) * (1 + v)) / SR
        for h in range(1, 10): x += np.sin(ph * h + h) / h ** (2.1 - .5 * a) * (1 if h < 5 else .6)
    return x * np.minimum(t / .11, 1) * np.minimum((s + .35 - t) / .35, 1) * .34


def flute(m, s):
    t = T(s + .3); f = hz(m); v = np.minimum(t / .6, 1) * .004 * np.sin(2 * np.pi * 5.3 * t)
    ph = 2 * np.pi * np.cumsum(f * (1 + v)) / SR
    return (np.sin(ph) + .28 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + lp(hp(noise(s + .3), f * .8), f * 2.5) * .12) * np.minimum(t / .09, 1) * np.minimum((s + .3 - t) / .3, 1) * .4


def chord(p, c, b, beats, a, f=strings, wet=.6, up=0, **k):
    for i, m in enumerate(c):
        q = i / max(len(c) - 1, 1); p.put(f(m + up, beats * p.b, **k) * a, b, 1 - .6 * q, .4 + .6 * q, wet)


def line(p, root, scale, at, a, f, speed=1.0, wet=.5, upto=99, l=1.0, r=1.0, notes=THEME):
    for b, n, d in notes:
        if b < upto: p.put(f(root + scale[n], d * speed * p.b) * a, at + b * speed, l, r, wet)


def drums(p, b0, pattern, a=1.0, low=62, wet=.3):
    for b, g in pattern: p.put(taiko(low + 12 * (b % 1 != 0)) * g * a, b0 + b, 1, .85, wet)


def theme():
    """The title, and the end. Alone at first, then everybody."""
    p = Tape(80, 48); D = (38, (62, 66, 69)); Bm = (35, (62, 66, 71)); G = (43, (59, 62, 67)); A = (45, (61, 64, 69)); Fs = (42, (61, 66, 69)); Em = (40, (59, 64, 67))
    turn = (D, D, G, D, Em, A, G, A)
    song = turn + turn + (Bm, G, D, A, Bm, G, Em, A) + turn + (Bm, Fs, G, D, Em, G, A, A) + (G, A, D, Bm, G, A, D, D)
    for i, (root, c) in enumerate(song):
        b0 = i * 4; part = i // 8; g = (.25, .5, .7, 1, .85, .45)[part]
        for k, n in enumerate((0, 2, 1, 2, 0, 2, 1, 2)):
            if part in (0, 1, 2, 5) or k % 2 == 0: p.put(pluck(c[n] + 12, 2.6) * .15, b0 + k * .5, .4 + .5 * (k % 2), .9 - .5 * (k % 2), .8)
        p.put(pluck(root + 12, 3, .8) * .3, b0, wet=.5)
        if part:
            p.put(strings(root, 4.1 * p.b, .4, .8) * .5 * g, b0, wet=.6); chord(p, c, b0, 4.1, .17 * g, bright=.7, rise=.7)
        if part in (3, 4): chord(p, c, b0, 4, .09, choir, 1.2, 12); chord(p, c, b0, 3.8, .09 * g, brass, .6, -12); drums(p, b0, ((0, .8), (1.5, .3), (2, .5), (3, .3), (3.5, .4)), .5)
        if part == 2: drums(p, b0, ((0, .6), (3, .25)), .4)
    line(p, 74, MAJOR, 0, .2, flute, wet=1)
    line(p, 62, MAJOR, 32, .34, horn, wet=.8); line(p, 74, MAJOR, 32, .1, strings)
    for b, m, d in ((64, 78, 3), (67, 76, 1), (68, 74, 4), (72, 74, 3), (75, 76, 1), (76, 73, 4), (80, 78, 3), (83, 79, 1), (84, 81, 3), (87, 79, 1), (88, 78, 4), (92, 76, 4), (128, 83, 3), (131, 81, 1), (132, 78, 4), (136, 79, 3), (139, 78, 1), (140, 74, 4), (144, 76, 3), (147, 78, 1), (148, 79, 3), (151, 81, 1), (152, 85, 4), (156, 81, 4)):
        p.put(strings(m, d * p.b, 1, .25) * .24, b, 1, .8, .8); p.put(horn(m - 12, d * p.b) * .2, b, .8, 1, .8)
    line(p, 74, MAJOR, 96, .26, strings, wet=.8); line(p, 62, MAJOR, 96, .3, brass, wet=.6); line(p, 74, MAJOR, 96, .12, choir, wet=1.2)
    for b, m, d in ((160, 74, 3), (163, 78, 1), (164, 81, 4), (168, 78, 3), (171, 76, 1), (172, 74, 8), (184, 69, 2), (186, 74, 5)): p.put(flute(m, d * p.b) * .2, b, .9, 1, 1.1)
    save('music_theme', p.done(3.6, 4200), .62, True)


def fight(p, chords, beats, bars, build):
    for i in range(bars): build(i, *chords[i % len(chords)], i * beats)


def battle2():
    """The chase: six to the bar, bows bouncing."""
    p = Tape(150, 36); six = 6 # beats are eighths of a kind: 24 bars of six
    ch = [(38, (62, 65, 69)), (38, (62, 65, 69)), (36, (60, 64, 67)), (36, (60, 64, 67)), (34, (58, 62, 65)), (34, (58, 62, 65)), (41, (60, 65, 69)), (45, (61, 64, 69))]
    def build(i, root, c, b0):
        part = i // 8
        for k in range(12):
            n = (root + 12, c[0], c[1], root + 12, c[0], c[2])[k % 6] if part != 2 or k % 12 < 8 else c[k % 3] + 12
            p.put(bow(n, .16, 1 if k % 3 == 0 else .62) * .8, b0 + k * .5, .8, .6, .25); p.put(bow(root, .18, 1 if k % 6 == 0 else .4) * .6, b0 + k * .5, .7, .9, .15)
        drums(p, b0, ((0, 1), (1.5, .5), (3, .8), (4, .35), (4.5, .55), (5, .35), (5.5, .5)) if i % 2 else ((0, 1), (1.5, .4), (3, .8), (4.5, .5)), .62)
        p.put(kick() * .55, b0, wet=.05); p.put(kick() * .55, b0 + 3, wet=.05); p.put(snare() * .34, b0 + 3, wet=.4)
        if part: chord(p, c, b0, 6, .12, bright=1.1, rise=.1, up=12); p.put(hat(40) * .12, b0 + 1.5); p.put(hat(40) * .12, b0 + 4.5)
        if part != 1:
            for b in ((0, 4.5) if i % 2 else (0,)): chord(p, (root + 12, c[0], c[2]), b0 + b, .8, .24, brass, .5, power=1.2)
    fight(p, ch, six, 24, build)
    for b, m, d in ((48, 74, 4.5), (52.5, 77, 1.5), (54, 81, 6), (60, 79, 4.5), (64.5, 76, 1.5), (66, 72, 6), (72, 74, 4.5), (76.5, 77, 1.5), (78, 82, 6), (84, 81, 6), (90, 85, 6),
                    (96, 86, 3), (99, 84, 1.5), (100.5, 81, 1.5), (102, 77, 6), (108, 84, 3), (111, 82, 1.5), (112.5, 79, 1.5), (114, 76, 6), (120, 82, 3), (123, 81, 1.5), (124.5, 77, 1.5), (126, 74, 6), (132, 77, 6), (138, 76, 6)):
        p.put(horn(m - 12, d * p.b, 1.3) * .36, b, .9, 1, .5); p.put(strings(m, d * p.b, 1.2, .06) * .2, b, 1, .8, .6)
        if b >= 96: p.put(brass(m - 12, d * p.b, 1.1) * .2, b, 1, 1, .5)
    save('music_battle2', np.tanh(p.done(2.2) * .62), .74, True)


def battle3():
    """Five to the bar, and all of them heavy."""
    p = Tape(112, 30); ch = [(38, (57, 62, 65)), (38, (57, 62, 65)), (39, (58, 63, 67)), (38, (57, 62, 66)), (34, (58, 62, 65)), (36, (58, 60, 64)), (39, (58, 63, 67)), (33, (57, 61, 64))]
    def build(i, root, c, b0):
        part = i // 8
        for b, d, a in ((0, .33, 1), (1 / 3, .33, .6), (2 / 3, .33, .6), (1, 1, .9), (2, 1, .9), (3, .5, .8), (3.5, .5, .7), (4, 1, .9)):
            p.put(bow(root + 12, .3 if d >= .5 else .15, a) * 1.0, b0 + b, .9, .7, .3); p.put(bow(root, .3 if d >= .5 else .15, a), b0 + b, .7, .9, .3); p.put(taiko(56) * .42 * a, b0 + b, 1, .8, .3)
        p.put(kick(40) * .7, b0, wet=.1); p.put(snare() * .3, b0 + 3, wet=.6); p.put(snare() * .16, b0 + 3.5, wet=.6)
        if part or i > 3: chord(p, c, b0, 4.6, .16, brass, .5, power=.7 + .25 * part); chord(p, c, b0, 5, .1, choir, 1, 12)
        if part == 2:
            for k in range(10): p.put(bow(c[k % 3] + 24, .14, .5 + .5 * (k % 5 == 0)) * .5, b0 + k * .5, .3 + .06 * k, .9 - .06 * k, .5)
    fight(p, ch, 5, 24, build)
    for b, m, d in ((40, 74, 3), (43, 77, 2), (45, 81, 5), (50, 82, 3), (53, 79, 2), (55, 78, 5), (60, 77, 3), (63, 74, 2), (65, 76, 5), (70, 79, 3), (73, 82, 2), (75, 81, 5), (80, 86, 5), (85, 81, 3), (88, 77, 2), (90, 87, 5), (95, 86, 5), (100, 82, 3), (103, 77, 2), (105, 84, 5), (110, 82, 5), (115, 81, 5)):
        p.put(brass(m - 12, d * p.b, 1.1) * .3, b, .8, 1, .5); p.put(strings(m, d * p.b, 1.2, .1) * .17, b, 1, .8, .6)
    save('music_battle3', np.tanh(p.done(2.8) * .6), .74, True)


def battle4():
    """Knives: a machine that will not stop, with cold strings over it."""
    p = Tape(128, 32); ch = [(40, (59, 64, 67)), (40, (59, 64, 67)), (43, (59, 62, 67)), (42, (57, 62, 66)), (36, (60, 64, 67)), (36, (60, 64, 67)), (45, (60, 64, 69)), (47, (59, 63, 66))]
    for i in range(32):
        root, c = ch[i // 2 % 8] if i < 16 else ch[i % 8]; b0 = i * 4; part = i // 8
        for k in range(16):
            n = root + (0, 0, 12, 0, 0, 7, 0, 12, 0, 0, 12, 0, 3 if root in (40, 45) else 4, 0, 7, 12)[k]
            p.put(synth(n, .2, 420 + 260 * part + 600 * (k % 4 == 2)) * .72, b0 + k * .25, wet=.04)
        for k in range(4):
            p.put(kick() * .72, b0 + k, wet=.03); p.put(hat(38) * .15, b0 + k + .5, .8, 1)
            if part: p.put(hat() * .09, b0 + k + .25, 1, .5); p.put(hat() * .09, b0 + k + .75, .5, 1)
        if part:
            for k in (1, 3): p.put(snare() * .5, b0 + k, wet=.25)
        if i % 2 == 0: chord(p, c, b0, 8 if i < 16 else 4, .15, bright=.9, rise=.4, up=12)
        elif i >= 16: chord(p, c, b0, 4, .15, bright=.9, rise=.4, up=12)
        if part in (1, 3):
            for k in range(8):
                if (k * 3 + i) % 5: p.put(synth(c[(k * 2) % 3] + 24, .34, 3000) * .15, b0 + k * .5, .2 + .1 * k, .9 - .1 * k, .7)
        if part >= 2: drums(p, b0, ((0, .9), (.75, .5), (2.5, .7), (3.25, .4), (3.5, .6)), .45)
    for b, m, d in ((32, 76, 6), (38, 78, 2), (40, 79, 6), (46, 81, 2), (48, 83, 6), (54, 79, 2), (56, 78, 8), (64, 88, 4), (68, 83, 4), (72, 86, 3), (75, 84, 1), (76, 81, 4), (80, 79, 4), (84, 76, 4), (88, 81, 4), (92, 78, 4), (96, 88, 3), (99, 90, 1), (100, 91, 4), (104, 90, 3), (107, 86, 1), (108, 81, 4), (112, 84, 4), (116, 88, 4), (120, 84, 4), (124, 87, 4)):
        p.put(strings(m, d * p.b, 1.3, .12) * .26, b, 1, .85, .7)
        if b >= 64: p.put(horn(m - 12, d * p.b, 1.2) * .26, b, .85, 1, .6)
    save('music_battle4', np.tanh(p.done(2.0) * .7), .72, True)


def battle5():
    """The same fight, when you believe that you can win it."""
    p = Tape(138, 40); ch = [(38, (62, 66, 69)), (43, (62, 67, 71)), (45, (61, 64, 69)), (47, (62, 66, 71)), (43, (62, 67, 71)), (38, (62, 66, 69)), (40, (59, 64, 67)), (45, (61, 64, 69))]
    for i in range(40):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        for k in range(8):
            p.put(bow(root + (12 if k in (3, 6) else 0), .17, 1 if k % 4 == 0 else .6) * .95, b0 + k * .5, .8, .8, .2)
        if part != 3:
            for k in range(16): p.put(bow(c[(0, 1, 2, 1)[k % 4]] + (12 if part in (2, 4) else 0), .1, .9 if k % 4 == 0 else .5) * .42, b0 + k * .25, .35 + .4 * (k % 2), .75 - .4 * (k % 2), .35)
        drums(p, b0, ((0, 1), (1.5, .5), (2, .7), (3, .4), (3.5, .7)) if i % 2 == 0 else ((0, 1), (.5, .4), (1.5, .6), (2.5, .7), (3, .6), (3.25, .5), (3.5, .7), (3.75, .7)), .5 if part != 3 else .3)
        for k in (1, 3): p.put(snare() * (.34 if part != 3 else .14), b0 + k, wet=.35)
        for k in (0, 2): p.put(kick() * .5, b0 + k, wet=.05)
        chord(p, c, b0, 4, .13 if part else .08, bright=1.0, rise=.15, up=12 if part == 4 else 0)
        if part in (0, 2, 4): chord(p, (root + 12, c[0], c[2]), b0, .7, .2, brass, .5, power=1.1); chord(p, (root + 12, c[0], c[2]), b0 + 1.5, .5, .15, brass, .5, power=1.1)
        if part == 4: chord(p, c, b0, 4, .1, choir, 1, 12)
    line(p, 62, MAJOR, 32, .36, horn, wet=.5); line(p, 74, MAJOR, 32, .16, strings, wet=.6)
    for b, m, d in ((64, 81, 3), (67, 78, 1), (68, 79, 3), (71, 83, 1), (72, 81, 4), (76, 78, 4), (80, 79, 3), (83, 76, 1), (84, 78, 3), (87, 81, 1), (88, 79, 4), (92, 76, 4), (96, 74, 6), (102, 76, 2), (104, 73, 8), (112, 74, 6), (118, 78, 2), (120, 76, 8)):
        p.put(strings(m, d * p.b, 1.1, .1) * .26, b, 1, .8, .7); p.put(horn(m - 12, d * p.b) * .2, b, .8, 1, .7)
    line(p, 74, MAJOR, 128, .22, strings, wet=.6); line(p, 62, MAJOR, 128, .34, brass, wet=.45, l=.9); line(p, 69, MAJOR, 128, .1, brass, wet=.45, r=.7)
    save('music_battle5', np.tanh(p.done(2.4) * .62), .74, True)


def tea():
    """The hangar, late: an electric piano, and nobody in a hurry."""
    p = Tape(72, 32); ch = [(38, (57, 61, 66, 69)), (43, (59, 62, 66, 69)), (40, (59, 62, 67, 71)), (45, (57, 61, 64, 71)), (42, (57, 61, 64, 69)), (47, (57, 62, 66, 69)), (43, (59, 62, 66, 71)), (45, (59, 62, 64, 69))]
    for i in range(32):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        for b, d, a in ((0, 1.4, 1), (1.5, 1, .6), (2.66, 1.2, .75)) if i % 2 else ((0, 2.2, 1), (2.66, 1.2, .7)):
            for k, m in enumerate(c): p.put(keys(m, d * p.b, .45 * a) * .17 * a, b0 + b + .012 * k, .9 - .15 * k, .45 + .15 * k, .45)
        p.put(pluck(root, 3, 1.2) * .5, b0, wet=.2); p.put(pluck(root + (7 if i % 2 else 12), 1.6, 1.2) * .3, b0 + 2.66, wet=.2)
        if part: # brushes
            for k in range(4): p.put(lp(hat(26), 7000) * (.12 if k % 2 else .07), b0 + k, .7, 1, .25); p.put(lp(hat(50), 7000) * .05, b0 + k + .66, 1, .7, .25)
        if part >= 2: chord(p, c, b0, 4.1, .06, bright=.4, rise=1.2)
    for at, m0, f, a in ((32, 74, flute, .15), (96, 74, keys, .3)): line(p, m0, MAJOR, at, a, f, wet=.9)
    for b, m, d in ((66.66, 81, 1.3), (68, 78, 3), (74.66, 79, 1.3), (76, 76, 3), (82, 73, 1), (83, 74, 1), (84, 78, 3), (90.66, 74, 1.3), (92, 71, 3)): p.put(keys(m, d * p.b, .6) * .32, b, .6, 1, .8)
    save('music_tea', p.done(2.6, 3000), .5, True)


def calm2():
    """An early watch: picked strings going round, and a long way to see."""
    p = Tape(92, 32); ch = [(38, (62, 65, 69)), (36, (60, 64, 67)), (34, (58, 62, 65)), (41, (60, 65, 69)), (43, (58, 62, 67)), (38, (57, 62, 65)), (34, (58, 62, 65)), (36, (60, 64, 67))]
    for i in range(32):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        for k, n in enumerate((0, 1, 2, 3, 1, 2, 3, 2)):
            m = (c + (c[0] + 12,))[n] + (12 if part == 2 else 0); p.put(pluck(m, 2) * .2 * (1 if k % 4 == 0 else .7), b0 + k * .5, .35 + .08 * k, .95 - .08 * k, .6)
        p.put(pluck(root + 12, 3, .9) * .34, b0, wet=.4); chord(p, c, b0, 4.2, .08 + .025 * part, bright=.5, rise=1); p.put(strings(root, 4.2 * p.b, .3, 1) * .3, b0, wet=.5)
        if part > 1: drums(p, b0, ((0, .5), (2.5, .25)), .3, 50, .7)
    line(p, 74, MINOR, 32, .14, flute, wet=1); line(p, 62, MINOR, 96, .22, horn, wet=.9)
    for b, m, d in ((64, 81, 6), (70, 79, 2), (72, 76, 8), (80, 74, 6), (86, 77, 2), (88, 76, 8)): p.put(strings(m, d * p.b, .8, .8) * .14, b, 1, .8, 1); p.put(choir(m, d * p.b) * .06, b, .8, 1, 1.2)
    save('music_calm2', p.done(3.4, 3800), .55, True)


def calm3():
    """A waltz for nobody in particular."""
    p = Tape(96, 24); ch = [(43, (59, 62, 67)), (40, (59, 64, 67)), (36, (60, 64, 67)), (38, (60, 62, 66)), (43, (59, 62, 67)), (47, (59, 62, 66)), (36, (60, 64, 69)), (38, (60, 62, 66))]
    for i in range(32):
        root, c = ch[i % 8]; b0 = i * 3; part = i // 8
        p.put(pluck(root + 12, 2.6, .9) * .34, b0, wet=.4)
        for b in (1, 2):
            for k, m in enumerate(c): p.put(pluck(m, 1.4) * .11, b0 + b + .03 * k, .5 + .2 * k, .9 - .2 * k, .6)
        chord(p, c, b0, 3.2, .05 + .02 * part, bright=.5, rise=.9); p.put(strings(root, 3.2 * p.b, .3, .9) * .24, b0, wet=.5)
        if part % 2: [p.put(bell(c[k] + 24, 2.4) * .05, b0 + k, .4 + .25 * k, .9 - .25 * k, 1.3) for k in range(3)]
    tune = ((0, 74, 2), (2, 71, 1), (3, 76, 3), (6, 79, 2), (8, 76, 1), (9, 74, 3), (12, 71, 2), (14, 74, 1), (15, 78, 2), (17, 74, 1), (18, 76, 1.5), (19.5, 74, 1.5), (21, 69, 3))
    for at, f, a, up in ((24, flute, .17, 0), (48, strings, .16, 0), (72, flute, .13, 12), (72, horn, .17, -12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b) * a, at + b, 1, .85, .9)
    save('music_calm3', p.done(3.4, 3800), .52, True)


def race2():
    """The other race: a broken beat, and a bass that jumps."""
    p = Tape(144, 32); ch = [(45, (60, 64, 69)), (41, (60, 65, 69)), (36, (60, 64, 67)), (43, (59, 62, 67))]
    for i in range(32):
        root, c = ch[i // 2 % 4]; b0 = i * 4; part = i // 8
        for b, o in ((0, 0), (.75, 0), (1.25, 12), (1.75, 0), (2.5, 7), (3, 12), (3.5, 10 if root == 45 else 12)): p.put(synth(root - 12 + o, .3, 900 + 300 * (i % 4)) * .9, b0 + b, wet=.04)
        for b in (0, 1.5, 2.5): p.put(kick() * .75, b0 + b, wet=.03)
        for b in (1, 3): p.put(snare() * .6, b0 + b, wet=.18)
        for b in (1.75, 2.25, 3.75): p.put(snare() * .13, b0 + b, wet=.1)
        for k in range(8): p.put(hat(80 if k % 2 == 0 else 45) * .13, b0 + k * .5, .8, 1 - .3 * (k % 2))
        if part:
            for k in range(16):
                if (k * 7 + i * 3) % 8 < 5: p.put(synth(c[k % 3] + 12 * (1 + (k // 4) % 2), .22, 2400) * .16, b0 + k * .25, .2 + .7 * (k % 2), .9 - .7 * (k % 2), .5)
        if i % 2 == 0: chord(p, c, b0, 8, .13, bright=1.0, rise=.2, up=12 if part > 1 else 0)
    for b, m, d in ((32, 76, 3), (35, 79, 1), (36, 81, 4), (40, 84, 3), (43, 81, 1), (44, 79, 4), (48, 76, 3), (51, 74, 1), (52, 72, 4), (56, 74, 4), (60, 71, 4), (96, 88, 3), (99, 86, 1), (100, 84, 4), (104, 81, 3), (107, 84, 1), (108, 86, 4), (112, 88, 3), (115, 91, 1), (116, 88, 4), (120, 86, 4), (124, 83, 4)):
        p.put(synth(m, d * p.b + .3, 3600) * .46, b, 1, .85, .7); p.put(strings(m, d * p.b, 1.3, .1) * .16, b, .85, 1, .6)
    save('music_race2', np.tanh(p.done(1.7) * .8), .7, True)


def deep2():
    """Something is out there, and it is not in a hurry either."""
    p = Tape(58, 20); ch = [(36, (55, 60, 63, 67)), (37, (56, 61, 65, 68)), (36, (55, 58, 63, 67)), (34, (53, 58, 61, 65)), (32, (56, 60, 63, 68))]
    for i, (root, c) in enumerate(ch):
        b0 = i * 16; p.put(strings(root, 17, .2, 4) * .7, b0, wet=.6); p.put(strings(root - 12, 17, .3, 5) * .4, b0, wet=.3)
        for k, m in enumerate(c): p.put(choir(m, 10) * .11, b0 + 2 * k, .9 - .2 * k, .3 + .2 * k, 1.3); p.put(strings(m + 12, 7, .9, 3) * .05, b0 + 8 + k, .3 + .2 * k, .9 - .2 * k, 1.2)
        for b, k in ((1, 3), (1.5, 2), (5, 0), (9, 1), (9.5, 3), (13, 2)): p.put(pluck(c[k] + 24, 3.5, .2) * .13, b0 + b, rng.random() * .6 + .4, rng.random() * .6 + .4, 1.6)
        for b in (0, 6, 8, 14): p.put(taiko(40) * .3, b0 + b, wet=1)
        for k in range(16): t = T(.3); p.put(np.sin(2 * np.pi * 52 * t) * np.exp(-t * 14) * np.minimum(t * 60, 1) * (.24 if k % 4 == 0 else .12), b0 + k, wet=.1)
        p.put(flute(c[2] + 12, 4) * .07, b0 + 11, .5, 1, 1.8)
    save('music_deep2', p.done(4.6, 2600), .6, True)


def grand2():
    """Everybody at once."""
    p = Tape(104, 40); ch = [(38, (57, 62, 65)), (46, (58, 62, 65)), (41, (57, 60, 65)), (36, (55, 60, 64)), (38, (57, 62, 65)), (43, (58, 62, 67)), (46, (58, 62, 65)), (45, (57, 61, 64))]
    sung = ch[:2] + [(43, (58, 62, 67)), (38, (57, 62, 65))] + ch[4:] # what fits under the melody
    for i in range(40):
        b0 = i * 4; part = i // 8; root, c = (sung if part in (1, 2, 4) else ch)[i % 8]
        for k in range(16): p.put(bow((root + 12, c[0], c[1], c[2])[(k * 3) % 4] + (12 if k % 4 else 0), .12, .9 if k % 4 == 0 else .5) * .55, b0 + k * .25, .4 + .3 * (k % 2), .8 - .3 * (k % 2), .3)
        for k in range(4): p.put(bow(root, .4) * .9, b0 + k, wet=.3)
        drums(p, b0, ((0, 1), (.75, .5), (1.5, .8), (2.5, .9), (3, .6), (3.5, .8)) if i % 2 else ((0, 1), (1, .5), (1.5, .8), (2, .7), (3, .7)), .55 if part != 2 else .2, 56)
        if part != 2: p.put(snare() * .3, b0 + 1, wet=.5); p.put(snare() * .34, b0 + 3, wet=.5); p.put(kick(40) * .5, b0, wet=.1)
        chord(p, c, b0, 4, .16 if part != 2 else .1, brass if part in (0, 3) else strings, .5); chord(p, c, b0, 4, .13 if part else .06, choir, .9, 12); p.put(brass(root, 3.6 * p.b, 1.1) * .3, b0, wet=.4)
    line(p, 62, MINOR, 32, .36, brass, wet=.5); line(p, 74, MINOR, 32, .18, strings, wet=.6)
    line(p, 74, MINOR, 64, .22, choir, wet=1.2); line(p, 74, MINOR, 64, .12, flute, wet=1)
    for b, m, d in ((96, 81, 3), (99, 84, 1), (100, 86, 4), (104, 84, 3), (107, 81, 1), (108, 79, 4), (112, 77, 3), (115, 81, 1), (116, 82, 4), (120, 81, 4), (124, 85, 4)): p.put(brass(m - 12, d * p.b, 1.1) * .32, b, .8, 1, .5); p.put(strings(m, d * p.b, 1.2, .1) * .2, b, 1, .8, .6)
    line(p, 74, MINOR, 128, .3, brass, wet=.5); line(p, 62, MINOR, 128, .24, brass, wet=.5); line(p, 86, MINOR, 128, .12, strings, wet=.7); line(p, 74, MINOR, 128, .14, choir, wet=1)
    save('music_grand2', np.tanh(p.done(3.0) * .56), .76, True)


def grove():
    """Among the great trees: a slow turn in three, like something coming down through the air and taking its time."""
    p = Tape(84, 48); ch = [(41, (60, 64, 69)), (36, (60, 64, 67)), (38, (57, 62, 65)), (46, (58, 62, 69)), (41, (60, 65, 69)), (43, (58, 62, 67)), (46, (58, 62, 65)), (36, (58, 64, 67))]
    for i in range(64):
        root, c = ch[i // 2 % 8]; b0 = i * 3; part = i // 16
        for k, (b, n) in enumerate(((0, 0), (.5, 1), (1, 2), (1.5, 3), (2, 2), (2.5, 1))): # the harp
            m = (c + (c[0] + 12,))[n] + (12 if part in (1, 3) and i % 2 else 0); p.put(pluck(m, 2.6, .35) * .2 * (1 if k == 0 else .62), b0 + b, .3 + .12 * k, .95 - .12 * k, .8)
        if i % 2 == 0:
            p.put(pluck(root, 4, 1.1) * .42, b0, wet=.4); chord(p, c, b0, 6.1, .09 + .03 * (part > 0), rise=1.2); p.put(strings(root, 6 * p.b, .5, 1) * .16, b0, wet=.5)
            if part == 3: chord(p, c, b0, 6.1, .07, choir, 1.2, 12)
        if part and i % 4 == 3: # leaves
            for k, m in enumerate((c[2] + 24, c[1] + 24, c[0] + 24, c[2] + 12, c[1] + 12)): p.put(pluck(m, 1.6, .2) * .1, b0 + .5 + k * .33, .2 + .18 * k, 1 - .18 * k, 1.3)
    tune = ((0, 72, 3), (3, 69, 2), (5, 70, 1), (6, 67, 4.5), (12, 69, 2), (14, 70, 1), (15, 69, 2), (17, 65, 1), (18, 65, 4.5), (24, 72, 3), (27, 77, 2), (29, 76, 1), (30, 74, 3), (33, 70, 2), (35, 72, 1), (36, 74, 2), (38, 70, 1), (39, 69, 2), (41, 65, 1), (42, 67, 5))
    for at, f, a, up in ((48, flute, .17, 0), (96, horn, .2, -12), (144, strings, .15, 0), (144, flute, .12, 12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b + .2) * a, at + b, .85, 1, .8)
    save('music_grove', p.done(3.6, 3600), .54, True)


def leaves():
    """The quiet one: a piano in a cold room, and later a voice or two."""
    p = Tape(58, 24); ch = [(38, (57, 62, 65)), (34, (58, 62, 65)), (41, (57, 60, 65)), (36, (55, 60, 64)), (43, (58, 62, 67)), (38, (57, 62, 65)), (34, (58, 62, 65)), (45, (57, 61, 64))]
    for i in range(24):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        for b, m in ((0, root), (1, c[0]), (1.5, c[1]), (2, c[2]), (3, c[1])): p.put(keys(m, 3.4, .32) * (.26 if b == 0 else .16), b0 + b, .8, .75, .9)
        if part: chord(p, c, b0, 4.2, .055 + .03 * (part > 1), rise=1.6, wet=1.0)
        if part == 2: p.put(choir(c[2] + 12, 4 * p.b) * .07, b0, .6, 1, 1.4); p.put(choir(c[0] + 12, 4 * p.b) * .06, b0, 1, .6, 1.4)
    tune = ((0, 77, 1.5), (1.5, 76, .5), (2, 74, 2), (5, 72, 1), (6, 74, 2), (8, 77, 1.5), (9.5, 79, .5), (10, 81, 2), (13, 79, 1), (14, 76, 2), (16, 74, 1.5), (17.5, 76, .5), (18, 77, 2), (21, 74, 1), (22, 69, 2), (24, 70, 1.5), (25.5, 72, .5), (26, 74, 2), (28, 73, 3))
    for at, f, a in ((32, keys, .32), (64, keys, .26), (64, bow, .0)):
        for b, m, d in tune:
            if a: p.put(f(m, d * p.b + 1.4, .4) * a, at + b, 1, .85, 1)
    for b, m, d in tune: p.put(strings(m, d * p.b + .3, .8, .3) * .1, 64 + b, .7, 1, 1.1)
    save('music_leaves', p.done(4.2, 2800), .54, True)


def battle6():
    """Cutlass: a chase in six, with bouncing bows and the melody on the horns."""
    p = Tape(196, 48); ch = [(38, (57, 62, 65)), (38, (57, 62, 65)), (34, (58, 62, 65)), (41, (57, 60, 65)), (43, (58, 62, 67)), (38, (57, 62, 65)), (46, (58, 62, 65)), (45, (57, 61, 64))]
    for i in range(32): # 32 bars of six
        root, c = ch[i % 8]; b0 = i * 6; part = i // 8
        for k in range(6):
            n = (root + 12, c[0], c[1], root + 12, c[2], c[1])[k]
            p.put(bow(n, .2, 1.1 if k % 3 == 0 else .7) * (.5 if k % 3 == 0 else .3), b0 + k, .9, .7, .3)
            if part and k % 3 == 2: p.put(bow(c[(k + i) % 3] + 12, .14, .8) * .2, b0 + k + .5, .5, 1, .4)
        p.put(strings(root, 6 * p.b, .8, .06) * .26, b0, wet=.4)
        p.put(kick() * .55, b0, wet=.05); p.put(kick() * .4, b0 + 3, wet=.05)
        if part: p.put(snare() * .3, b0 + 3, wet=.3); p.put(hat() * .1, b0 + 2, .6, 1); p.put(hat() * .1, b0 + 5, 1, .6)
        if part >= 2: drums(p, b0, ((0, .8), (2, .4), (3, .7), (4.5, .35), (5, .5)), .5)
        if part == 3: chord(p, c, b0, 5.8, .1, bright=1.2, rise=.2, up=12)
    tune = ((0, 62, 3), (3, 65, 2), (5, 64, 1), (6, 62, 3), (9, 69, 3), (12, 70, 3), (15, 69, 2), (17, 67, 1), (18, 65, 5), (24, 67, 3), (27, 70, 2), (29, 69, 1), (30, 65, 3), (33, 62, 3), (36, 65, 2), (38, 67, 1), (39, 70, 3), (42, 69, 5))
    for at, f, a, up in ((48, horn, .3, 0), (96, strings, .24, 12), (96, horn, .2, -12), (144, horn, .3, 0), (144, strings, .22, 12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b) * a, at + b, 1, .85, .6)
    save('music_battle6', np.tanh(p.done(2.2) * .75), .72, True)


def calm4():
    """Long way round: a plucked string, slowly, and a flute that has all day."""
    p = Tape(72, 24); ch = [(43, (59, 62, 66)), (40, (59, 64, 67)), (36, (60, 64, 67)), (38, (57, 62, 66)), (43, (59, 62, 67)), (47, (59, 62, 66)), (36, (60, 64, 71)), (38, (57, 60, 66))]
    for i in range(24):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        for b, m, a in ((0, root, .4), (.5, c[0], .2), (1, c[1], .22), (1.5, c[2], .24), (2, c[1], .2), (2.5, c[2], .22), (3, c[0] + 12, .2), (3.5, c[2], .16)): p.put(pluck(m, 3.2, .8) * a, b0 + b, .8, .7, .7)
        chord(p, c, b0, 4.2, .045 + .02 * part, rise=1.4, wet=.9)
        if part == 2 and i % 2 == 0: p.put(choir(c[2] + 12, 8 * p.b) * .05, b0, .6, 1, 1.3)
    tune = ((0, 74, 2), (2, 71, 1), (3, 74, 1), (4, 76, 3), (8, 79, 2), (10, 76, 1), (11, 74, 1), (12, 69, 3.5), (16, 71, 2), (18, 74, 1), (19, 76, 1), (20, 78, 3), (24, 76, 2), (26, 74, 1), (27, 71, 1), (28, 69, 3.5))
    for at, f, a, up in ((32, flute, .16, 0), (64, flute, .13, 0), (64, strings, .09, -12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b + .2) * a, at + b, .8, 1, .9)
    save('music_calm4', p.done(3.8, 3400), .54, True)


def tea2():
    """The late shift: an old piano, brushes, and somebody humming next door."""
    p = Tape(84, 24); ch = [(41, (57, 60, 64)), (38, (57, 60, 65)), (43, (58, 62, 65)), (36, (58, 62, 64)), (45, (55, 60, 64)), (38, (57, 60, 66)), (43, (58, 62, 65)), (36, (58, 64, 69))]
    for i in range(24):
        root, c = ch[i % 8]; b0 = i * 4; part = i // 8
        p.put(pluck(root, 1.2, 1.2) * .5, b0, wet=.2); p.put(pluck(root + 7, .9, 1.2) * .34, b0 + 2, wet=.2); p.put(pluck(root + (4 if i % 2 else 5), .5, 1.2) * .2, b0 + 3.5, wet=.2)
        for b in (1, 2.65, 3): chord(p, c, b0 + b, .7 if b != 3 else .4, .12, keys, .4, hard=.35)
        for b in (1, 3): p.put(hp(noise(.22), 3000) * np.exp(-T(.22) * 16) * .1, b0 + b, .7, 1, .3)
        for b in (0, 1.66, 2, 3.66): p.put(hat() * .035, b0 + b, 1, .6)
    tune = ((0, 72, 1.6), (1.66, 69, .3), (2, 72, 1), (3, 74, 2.6), (6, 72, .6), (6.66, 69, 1.2), (8, 70, 1.6), (9.66, 67, .3), (10, 70, 1), (11, 72, 2.6), (14, 70, .6), (14.66, 67, 1.2), (16, 76, 1.6), (17.66, 74, .3), (18, 72, 1), (19, 74, 2.6), (22, 69, 1.4), (24, 70, 1.6), (25.66, 72, .3), (26, 74, 1), (27, 67, 2), (30, 69, 1.5))
    for at, f, a, up in ((32, keys, .3, 0), (64, choir, .11, 0), (64, keys, .14, 12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b + .1) * a, at + b, .9, 1, .6)
    save('music_tea2', p.done(2.2, 3200), .54, True)


def tail():
    """Beside the long tail: cold bells in seven, wide strings underneath, and something that has been on its way for a long time."""
    p = Tape(126, 56); ch = [(38, (57, 62, 66)), (35, (57, 62, 66)), (43, (59, 62, 67)), (45, (57, 61, 64)), (42, (57, 61, 66)), (35, (59, 62, 66)), (40, (55, 59, 64)), (45, (57, 62, 64))]
    bell = lambda m, w=.1, s=1.4: pluck(m, s, .18) * w
    for i in range(64):
        root, c = ch[i // 2 % 8]; b0 = i * 3.5; part = i // 16; up = (c[0], c[1], c[2], c[0] + 12, c[2], c[1] + 12, c[1])
        for k, m in enumerate(up): p.put(bell(m + 12, .15 if k in (0, 4) else .09), b0 + k * .5, .25 + .1 * k, .95 - .1 * k, 1.1)
        if part: p.put(bell(c[i % 3] + 24, .07, 2), b0 + (i * 3 % 7) * .5, 1 if i % 2 else .3, .3 if i % 2 else 1, 1.6)
        if i % 2 == 0:
            p.put(pluck(root, 4, 1.0) * .4, b0, wet=.4); chord(p, c, b0, 7.1, .085 + .035 * (part > 1), rise=1.4, wet=.8); p.put(strings(root, 7 * p.b, .5, 1) * .16, b0, wet=.5)
            if part > 1: chord(p, c, b0, 7.1, .07, choir, 1.3, 12)
        if part in (1, 3):
            for b in (0, 2): p.put(kick(44) * .22, b0 + b, wet=.3)
            for k in range(7): p.put(hat() * (.03 if k % 2 else .018), b0 + k * .5, 1, .6)
    tune = ((0, 74, 4), (4, 78, 3), (7, 76, 3), (10, 74, 1), (11, 71, 3), (14, 74, 4), (18, 79, 3), (21, 78, 2), (23, 76, 5), (28, 78, 4), (32, 81, 3), (35, 79, 3), (38, 78, 1), (39, 74, 3), (42, 76, 4), (46, 71, 3), (49, 73, 2), (51, 76, 5))
    for at, f, a, up in ((56, flute, .16, 0), (112, horn, .2, -12), (168, strings, .16, 0), (168, flute, .11, 12), (168, horn, .14, -12)):
        for b, m, d in tune: p.put(f(m + up, d * p.b + .2) * a, at + b, .85, 1, .9)
    save('music_tail', p.done(3.8, 3800), .56, True)


ALL = dict(tail=tail, battle6=battle6, calm4=calm4, tea2=tea2, grove=grove, leaves=leaves, theme=theme, battle2=battle2, battle3=battle3, battle4=battle4, battle5=battle5, tea=tea, calm2=calm2, calm3=calm3, race2=race2, deep2=deep2, grand2=grand2)
if __name__ == '__main__':
    for name in sys.argv[1:] or ALL:
        ALL[name]()
