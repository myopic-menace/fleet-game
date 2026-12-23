"""Makes game/models/rock_far.glb: the third rock with 320 faces, for rubble that is a few dots wide on the screen.
Needs only numpy. python art/src/build_far_rock.py"""
import json, struct
from pathlib import Path
import numpy as np

MODELS = Path(__file__).resolve().parents[2] / "game/models"

def read(path):
    b = path.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, data = json.loads(b[20:20 + n]), b[28 + n:]
    at = j["meshes"][0]["primitives"][0]["attributes"]
    def get(k):
        a = j["accessors"][at[k]]; v = j["bufferViews"][a["bufferView"]]
        assert a["componentType"] == 5126 and "byteStride" not in v
        return np.frombuffer(data, "<f4", a["count"] * 3, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 3)
    return get("POSITION"), get("NORMAL")

def ball(times):
    g = (1 + 5 ** .5) / 2
    v = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    v = [np.array(p) / np.linalg.norm(p) for p in v]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(times):
        seen = {}
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                m = v[a] + v[b]; seen[k] = len(v); v.append(m / np.linalg.norm(m))
            return seen[k]
        f = [t for a, b, c in f for x, y, z in [(mid(a, b), mid(b, c), mid(c, a))] for t in ((a, x, z), (b, y, x), (c, z, y), (x, y, z))]
    return np.array(v), np.array(f)

pos, nor = read(MODELS / "rock2.glb")
way = pos / np.linalg.norm(pos, axis=1, keepdims=True)
v, f = ball(2)
near = np.argmax(v @ way.T, axis=1)
p, n, i = pos[near].astype("<f4"), nor[near].astype("<f4"), f.astype("<u2").ravel()
blob = p.tobytes() + n.tobytes() + i.tobytes()
j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "rock"}],
     "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2}]}],
     "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(p), "type": "VEC3", "min": p.min(0).tolist(), "max": p.max(0).tolist()},
                   {"bufferView": 1, "componentType": 5126, "count": len(n), "type": "VEC3"}, {"bufferView": 2, "componentType": 5123, "count": len(i), "type": "SCALAR"}],
     "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": p.nbytes}, {"buffer": 0, "byteOffset": p.nbytes, "byteLength": n.nbytes}, {"buffer": 0, "byteOffset": p.nbytes + n.nbytes, "byteLength": i.nbytes}],
     "buffers": [{"byteLength": len(blob)}]}
text = json.dumps(j).encode(); text += b" " * (-len(text) % 4)
(MODELS / "rock_far.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
print(len(p), "points,", len(f), "faces")
