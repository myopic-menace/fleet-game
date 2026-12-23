"""Makes game/fonts/Marks.ttf: the few signs Saira lacks (filled and empty dots and stars), so they look the same on every computer.
python build_marks.py   (needs fonttools)"""
import math, pathlib
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

UNIT, MID = 1000, 350

def ring(pen, r, back=False):
    pts = [(420 + r * math.cos(a * math.pi / 12), MID + r * math.sin(a * math.pi / 12)) for a in range(24)]
    line(pen, pts, back)

def star(pen, r, back=False):
    pts = [(420 + k * math.cos(math.pi / 2 + a * math.pi / 5), MID + k * math.sin(math.pi / 2 + a * math.pi / 5)) for a in range(10) for k in [r if a % 2 == 0 else r * 0.44]]
    line(pen, pts, back)

def line(pen, pts, back):
    pts = [(round(x), round(y)) for x, y in (pts if back else pts[::-1])]
    pen.moveTo(pts[0])
    for p in pts[1:]:
        pen.lineTo(p)
    pen.closePath()

def glyph(*parts):
    pen = TTGlyphPen(None)
    for shape, r, back in parts:
        shape(pen, r, back)
    return pen.glyph()

glyphs = {".notdef": glyph(), "dot": glyph((ring, 290, False)), "hole": glyph((ring, 290, False), (ring, 225, True)),
          "star": glyph((star, 430, False)), "gap": glyph((star, 430, False), (star, 300, True))}
f = FontBuilder(UNIT, isTTF=True)
f.setupGlyphOrder(list(glyphs))
f.setupCharacterMap({0x25CF: "dot", 0x25CB: "hole", 0x2605: "star", 0x2606: "gap"})
f.setupGlyf(glyphs)
f.setupHorizontalMetrics({n: (840, 0) for n in glyphs})
f.setupHorizontalHeader(ascent=900, descent=-250)
f.setupNameTable({"familyName": "Fleet Marks", "styleName": "Regular"})
f.setupOS2(sTypoAscender=900, sTypoDescender=-250, usWinAscent=900, usWinDescent=250)
f.setupPost()
f.save(pathlib.Path(__file__).parents[2] / "game/fonts/Marks.ttf")
