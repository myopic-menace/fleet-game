"""Adds the title to the posed pictures and writes release/steam-art and game/icon.png.

    godot --path game res://tests/pose.tscn -- --look=high POSES
    python art/src/steam_art.py POSES
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '../../release/steam-art')
poses = sys.argv[1]


def title(im, at, size, spread, anchor='lm'):
    font = ImageFont.truetype(os.path.join(HERE, '../../game/fonts/Saira.ttf'), size)
    font.set_variation_by_axes([600, 100])
    d = ImageDraw.Draw(im)
    wide = sum(font.getlength(c) + spread for c in 'FLEET') - spread
    x, y = at
    if anchor == 'mm':
        x -= wide / 2
    for c in 'FLEET':
        d.text((x, y), c, font=font, fill=(236, 246, 255, 255), anchor='lm')
        x += font.getlength(c) + spread


os.makedirs(OUT, exist_ok=True)
read = lambda n: Image.open(os.path.join(poses, n + '.png')).convert('RGB')
read('hero').save(os.path.join(OUT, 'hero.png'))
cover = read('cover'); title(cover, (300, 130), 116, 18, 'mm'); cover.save(os.path.join(OUT, 'cover.png'))
header = read('header'); title(header, (44, 66), 80, 12); header.save(os.path.join(OUT, 'header.png'))
logo = Image.new('RGBA', (760, 220), (0, 0, 0, 0)); title(logo, (380, 110), 170, 26, 'mm'); logo.save(os.path.join(OUT, 'logo.png'))
icon = read('icon')
icon.save(os.path.join(OUT, 'icon.png')); icon.save(os.path.join(HERE, '../../game/icon.png'))
