"""Rain on the canopy, and the blow of a very large hammer. Writes game/audio/rain.ogg and hammer.wav.

    python3 art/src/build_weather.py
"""
import os, subprocess, wave
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/audio/')
rng = np.random.default_rng(8)


def T(s): return np.arange(int(s * SR)) / SR


def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f / (1 + (np.maximum(q, 1) / hi) ** 4) * (1 - 1 / (1 + (q / lo) ** 4)), len(x))


def save(name, x, peak, ogg=False):
    x = np.atleast_2d(x.T).T; x = x / np.abs(x).max() * peak
    with wave.open(OUT + name + '.wav', 'wb') as w:
        w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', OUT + name + '.wav', '-c:a', 'libvorbis', '-q:a', '5', OUT + name + '.ogg'], check=True); os.remove(OUT + name + '.wav')


def rain(s=12, fade=2):
    n = int((s + fade) * SR); out = np.zeros((n, 2)); t = T(s + fade)
    for side in range(2):
        out[:, side] = band(rng.standard_normal(n), 900, 7000) * .5 * (1 + .25 * np.sin(2 * np.pi * t / 7 + side)) + band(rng.standard_normal(n), 90, 420) * .5
    for _ in range(1500): # single drops on the glass
        d = int(.05 * SR); u = np.arange(d) / SR; f = rng.uniform(900, 3800); at = rng.integers(0, n - d); pan = rng.random(); a = rng.uniform(.3, 1.6) ** 2 * .5
        hit = (np.sin(2 * np.pi * f * u * (1 - u * 3)) + rng.standard_normal(d) * .4) * np.exp(-u * rng.uniform(90, 260)) * a
        out[at:at + d, 0] += hit * (1 - pan); out[at:at + d, 1] += hit * pan
    k = int(fade * SR); w = np.linspace(0, 1, k)[:, None]
    head = out[:k] * np.sqrt(w) + out[-k:] * np.sqrt(1 - w)
    save('rain', np.concatenate([head, out[k:-k]]), .5, True)


def hammer():
    t = T(5.5); n = len(t)
    low = np.sin(2 * np.pi * np.cumsum(30 + 95 * np.exp(-t * 7)) / SR) * np.exp(-t * 1.5) * np.minimum(t / .002, 1)
    iron = sum(np.sin(2 * np.pi * f * t + p) * a * np.exp(-t * d) for f, a, d, p in ((61, .8, .7, 0), (97.3, .7, .9, 1), (151.7, .6, 1.2, 2), (233.1, .45, 1.6, 0), (377.9, .3, 2.4, 1), (611, .22, 3.6, 2), (987, .14, 5, 0)))
    crack = band(rng.standard_normal(n), 300, 5000) * np.exp(-t * 26) * 3
    tail = band(rng.standard_normal(n), 30, 260) * np.minimum(t / .08, 1) * np.exp(-t * 1.1) * 4
    save('hammer', np.tanh((low * 2 + iron * .9 + crack + tail) * 1.1) * np.minimum((5.5 - t) / .5, 1), .9)


rain()
hammer()
