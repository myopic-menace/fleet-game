"""Makes the noise that the cloud sea is made of: a cube that repeats, laid out as slices in one tall picture.
red: large soft lumps, green: small ones for the edges, blue: how high the towers stand (only the first slice counts)
python art/src/build_clouds.py   Needs numpy and pillow."""
import os
import numpy as np
from PIL import Image

N = 96
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/textures/clouds.png')
rng = np.random.default_rng(5)


def worley(cells, size=N, dims=3):
    """1 near a point, 0 far away; one point in every cell, wrapping round"""
    pts = rng.random((cells,) * dims + (dims,))
    ax = (np.arange(size) + .5) / size * cells
    g = np.stack(np.meshgrid(*[ax] * dims, indexing='ij'), -1).astype(np.float32)
    c = np.floor(g).astype(int); f = g - c
    best = np.full(g.shape[:-1], 9., np.float32)
    for o in np.ndindex(*(3,) * dims):
        o = np.array(o) - 1; q = (c + o) % cells
        p = pts[tuple(q[..., i] for i in range(dims))]
        best = np.minimum(best, ((o + p - f) ** 2).sum(-1))
    return 1 - np.clip(np.sqrt(best), 0, 1)


def level(x): x = x - x.min(); return x / x.max()


big = level(worley(4) * .6 + worley(9) * .28 + worley(18) * .12)
small = level(worley(8) * .55 + worley(17) * .3 + worley(30) * .15)
flat = level(sum(worley(c, N, 2) * a for c, a in ((3, .55), (7, .3), (15, .15))))
rgb = np.zeros((N * N, N, 3), np.uint8)
rgb[..., 0] = (big.reshape(N * N, N) * 255); rgb[..., 1] = (small.reshape(N * N, N) * 255); rgb[..., 2] = np.tile(flat, (N, 1)) * 255
Image.fromarray(rgb).save(OUT)
print(OUT, os.path.getsize(OUT) // 1000, 'KB', big.mean(), small.mean(), flat.mean())
