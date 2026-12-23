"""Models the dark school corridor on the way to the computer lab.

    python tools/make_hallway.py

1. Paints the small pixel pictures (signs, posters, brick, etched glass) into assets/sprites/hall/.
2. Runs Blender on this same file, which writes assets/models/source/hallway.blend (open this one to edit
   by hand) and assets/models/hallway.glb (what the game loads; pictures are matched by name).

Set BLENDER to the program's path if it is not in the usual place. Everything is original: the
layout follows a walk through the school, the posters are made up, and no photo is used.

Room space, in meters: x along the corridor, h up, z from the back wall toward the viewer.
One picture pixel is 3 cm, the size of one pixel of the characters.
"""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PICTURES = ROOT / 'assets' / 'sprites' / 'hall'
MODELS = ROOT / 'assets' / 'models'
WALL = 3.5
LENGTH = 60.0


# ------------------------------------------------------------------ pictures
def paint():
    import random
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype(str(ROOT / 'assets/fonts/Galmuri11-Bold.ttf'), 12)

    def new(w, h, color):
        im = Image.new('RGBA', (w, h), color)
        d = ImageDraw.Draw(im)
        d.fontmode = '1'
        return im, d

    def words(name, text, ink, paper, pad=4, big=1):
        probe = ImageDraw.Draw(Image.new('RGBA', (1, 1)))
        l, t, r, b = probe.textbbox((0, 0), text, font=font)
        im, d = new(r - l + pad * 2, b - t + pad * 2, paper)
        d.text((pad - l, pad - t), text, font=font, fill=ink)
        if big > 1:
            im = im.resize((im.width * big, im.height * big), Image.NEAREST)
        im.save(PICTURES / f'{name}.png')

    words('sign_library', '도서관', '#20180f', '#c9a07c', 3, 2)
    words('sign_return', '도서반납함', '#15151c', '#f4f1e6', 3)
    words('sign_welcome', 'WELCOME', '#ff8a3c', '#00000000', 2, 2)
    words('sign_council', '학생회의실', '#30402c', '#e7f3dc', 4)
    words('sign_music', '음악실', '#f1dfc8', '#4a2a22', 4, 2)

    # The lab's sign, with a circuit line running out of both ends.
    im, d = new(92, 26, '#7389cf')
    d.text((24, 7), '정보실', font=font, fill='#10152c')
    im2 = im.crop((22, 5, 64, 21)).resize((84, 32), Image.NEAREST)
    im, d = new(120, 36, '#7389cf')
    im.paste(im2, (18, 2))
    for x0, x1, x2 in ((0, 8, 14), (119, 111, 105)):
        d.line([(x0, 28), (x1, 28), (x2, 18)], fill='#10152c', width=2)
        d.rectangle([x2 - 1, 16, x2 + 1, 18], fill='#e8f7ff')
    im.save(PICTURES / 'sign_lab.png')

    # Emergency exit: the running figure on green.
    im, d = new(18, 14, '#0fae5c')
    d.rectangle([1, 1, 16, 12], fill='#18d071')
    d.rectangle([10, 3, 15, 12], fill='#eafff2')
    d.rectangle([6, 2, 7, 3], fill='#eafff2')
    d.line([(6, 5), (5, 8), (3, 10)], fill='#eafff2')
    d.line([(6, 7), (8, 9), (8, 11)], fill='#eafff2')
    d.line([(4, 5), (9, 6)], fill='#eafff2')
    im.save(PICTURES / 'exit.png')

    # Slogan strips on the stair risers.
    for i, (edge, dot) in enumerate((('#e2703a', '#d7322f'), ('#3b56c4', '#d7322f'), ('#8a4fc0', '#d7322f'),
                                     ('#4cab45', '#e9e9e9'), ('#3fa5d8', '#e9e9e9'), ('#dd3b58', '#f3d9dd'))):
        im, d = new(66, 5, edge)
        d.rectangle([8, 1, 64, 3], fill='#eeeae0')
        d.rectangle([1, 1, 5, 3], fill=dot)
        rng = random.Random(i)
        x = 11
        while x < 60:
            w = rng.randint(1, 3)
            d.line([(x, 2), (x + w, 2)], fill='#3a3a4a')
            x += w + 2
        im.save(PICTURES / f'strip_{i}.png')

    # Made-up posters: a sky, a title block and a few lines of "text".
    def poster(name, w, h, paper, band, shapes, seed):
        im, d = new(w, h, paper)
        d.rectangle([2, 2, w - 3, 7], fill=band)
        for kind, box, tone in shapes:
            getattr(d, kind)(box, fill=tone)
        rng = random.Random(seed)
        for y in range(h - 11, h - 2, 3):
            x = 3
            while x < w - 5:
                n = rng.randint(2, 5)
                d.line([(x, y), (min(w - 4, x + n), y)], fill=band)
                x += n + 2
        im.save(PICTURES / f'{name}.png')
    poster('poster_stars', 22, 32, '#1b2560', '#e9edff', [('ellipse', [6, 11, 15, 20], '#f5d76a'), ('ellipse', [9, 9, 17, 17], '#1b2560'), ('point', [4, 11], '#ffffff'), ('point', [18, 19], '#ffffff')], 1)
    poster('poster_code', 22, 32, '#ec9b2f', '#3a2410', [('rectangle', [5, 11, 16, 18], '#2a2238'), ('rectangle', [7, 13, 12, 13], '#7bf0c0'), ('rectangle', [7, 15, 14, 15], '#ff7b8b')], 2)
    poster('poster_book', 22, 32, '#6c3f2f', '#f3dcc0', [('polygon', [4, 18, 11, 13, 11, 19], '#fff2d8'), ('polygon', [18, 18, 11, 13, 11, 19], '#e4cda8')], 3)
    poster('poster_sea', 22, 32, '#4aa6d8', '#ffffff', [('polygon', [2, 20, 9, 11, 15, 20], '#2f7d55'), ('polygon', [10, 20, 15, 14, 19, 20], '#46a06a')], 4)
    poster('poster_note', 16, 22, '#f2efe4', '#55607c', [('rectangle', [4, 9, 11, 9], '#d8596b')], 5)
    poster('poster_club', 18, 26, '#ff9fb8', '#5a2040', [('ellipse', [5, 9, 12, 16], '#fff3f6')], 6)
    poster('poster_fest', 26, 34, '#fff3c4', '#e0483f', [('polygon', [4, 21, 13, 10, 21, 21], '#2f9e62'), ('rectangle', [12, 21, 14, 23], '#7a4a2c'), ('point', [12, 14], '#ffd84a'), ('point', [10, 18], '#ff5f5f'), ('point', [16, 18], '#57b7ff')], 7)

    # Brick: rows of warm blocks with dark joints (tiles every 32 x 24 pixels).
    im, d = new(64, 48, '#4c352c')
    rng = random.Random(9)
    for row in range(12):
        for col in range(-1, 9):
            x = col * 8 + (4 if row % 2 else 0)
            d.rectangle([x, row * 4, x + 6, row * 4 + 2], fill=rng.choice(['#b98364', '#c99a78', '#a66e52', '#d8b08c', '#8f5a45']))
    im.save(PICTURES / 'brick.png')

    # Wood slats of the library wall.
    im, d = new(32, 32, '#a9805f')
    for x in range(0, 32, 4):
        d.line([(x, 0), (x, 31)], fill='#6d4c37')
        d.line([(x + 1, 0), (x + 1, 31)], fill='#c49a76')
    im.save(PICTURES / 'slats.png')

    # Etched glass: rings, dots and bars.
    im, d = new(174, 50, '#5e9c90')
    rng = random.Random(4)
    for x in range(0, 174, 29):
        r = rng.randint(8, 13)
        cx, cy = x + 14, rng.randint(20, 32)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline='#cfeee4', width=3)
        d.ellipse([cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5], outline='#a9d6ca', width=1)
        for _ in range(5):
            px, py = x + rng.randint(2, 24), rng.choice([rng.randint(2, 9), rng.randint(40, 46)])
            d.ellipse([px, py, px + 2, py + 2], fill='#cfeee4')
        d.line([(x + 1, 14), (x + 9, 3)], fill='#cfeee4', width=2)
    im.save(PICTURES / 'etched.png')

    # Winter window: deer walking behind lit frosted glass.
    im, d = new(100, 80, '#bfe6d2')
    for y in range(56, 80):
        d.line([(0, y), (99, y)], fill='#a3d2bd')
    for x in (10, 42, 74):
        ink = '#3f6b5a'
        d.rectangle([x, 44, x + 12, 50], fill=ink)
        for leg in (0, 3, 9, 12):
            d.line([(x + leg, 50), (x + leg, 59)], fill=ink)
        d.line([(x + 12, 44), (x + 15, 37)], fill=ink, width=2)
        d.rectangle([x + 14, 35, x + 18, 37], fill=ink)
        d.line([(x + 14, 34), (x + 11, 28)], fill=ink)
        d.line([(x + 15, 34), (x + 17, 28)], fill=ink)
        d.line([(x + 12, 31), (x + 9, 30)], fill=ink)
        d.line([(x + 16, 31), (x + 19, 30)], fill=ink)
    im.save(PICTURES / 'deer.png')

    # Night outside.
    im, d = new(60, 34, '#101a44')
    for y in range(34):
        d.line([(0, y), (59, y)], fill=(16 + y, 26 + y, 68 + y * 2, 255))
    rng = random.Random(12)
    for _ in range(14):
        d.point((rng.randint(0, 59), rng.randint(0, 14)), fill='#dfe8ff')
    x = 0
    while x < 60:
        w, h = rng.randint(5, 9), rng.randint(6, 16)
        d.rectangle([x, 34 - h, x + w, 33], fill='#0a0e22')
        for yy in range(36 - h, 33, 3):
            for xx in range(x + 1, x + w, 2):
                if rng.random() < 0.25:
                    d.point((xx, yy), fill='#ffd27a')
        x += w + 1
    im.save(PICTURES / 'night.png')

    # Fire cabinet front.
    im, d = new(24, 42, '#8d8a86')
    d.rectangle([0, 0, 23, 41], outline='#5c5a58')
    d.rectangle([4, 3, 19, 9], fill='#4b2226')
    d.rectangle([5, 4, 9, 8], fill='#ff4a4a')
    d.rectangle([13, 5, 17, 7], fill='#ff4a4a')
    d.rectangle([5, 14, 11, 18], fill='#f0ebe0')
    d.rectangle([7, 33, 16, 35], fill='#f0ebe0')
    for y in (22, 26, 30):
        d.point((11, y), fill='#3a3a3a')
    im.save(PICTURES / 'cabinet.png')

    # Books, spines out.
    im, d = new(66, 14, '#2c2430')
    rng = random.Random(3)
    x = 1
    while x < 62:
        w, h = rng.randint(2, 4), rng.randint(9, 12)
        tone = rng.choice(['#c8504a', '#4f7fc2', '#d9b24c', '#5aa06a', '#e8e0cf', '#8a5bb0'])
        d.rectangle([x, 13 - h, x + w - 1, 13], fill=tone)
        x += w + (1 if rng.random() < 0.3 else 0)
    im.save(PICTURES / 'books.png')

    # Inside the lab, seen through the door windows: monitors in the dark.
    im, d = new(24, 28, '#0d2038')
    for y in (6, 16):
        for x in (2, 13):
            d.rectangle([x, y, x + 8, y + 5], fill='#58dcff')
            d.line([(x + 1, y + 2), (x + 5, y + 2)], fill='#0d3b55')
            d.line([(x + 1, y + 4), (x + 6, y + 4)], fill='#0d3b55')
    im.save(PICTURES / 'lab_window.png')


# ------------------------------------------------------------------ model
def model():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = {}

    def linear(code):
        return [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (int(code[i:i + 2], 16) / 255 for i in (1, 3, 5))] + [1.0]

    def material(name):
        found = bpy.data.materials.get(name)
        if found:
            return found
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        shader = m.node_tree.nodes['Principled BSDF']
        kind, _, rest = name.partition(':')
        if kind in ('pic', 'lit'):
            image = m.node_tree.nodes.new('ShaderNodeTexImage')
            image.image = bpy.data.images.load(str(PICTURES / f'{rest}.png'), check_existing=True)
            image.interpolation = 'Closest'
            m.node_tree.links.new(image.outputs['Color'], shader.inputs['Base Color'])
        else:
            shader.inputs['Base Color'].default_value = linear(rest)
        return m

    def quad(part, name, corners, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
        verts, faces, uvs = parts.setdefault((part, name), ([], [], []))
        n = len(verts)
        verts.extend((x, -z, h) for x, h, z in corners)
        faces.append((n, n + 1, n + 2, n + 3))
        uvs.extend(uv)

    def box(part, tone, x0, x1, h0, h1, z0, z1):
        name = tone if ':' in tone else 'flat:' + tone
        quad(part, name, [(x0, h0, z1), (x1, h0, z1), (x1, h1, z1), (x0, h1, z1)])
        quad(part, name, [(x1, h0, z0), (x0, h0, z0), (x0, h1, z0), (x1, h1, z0)])
        quad(part, name, [(x0, h1, z1), (x1, h1, z1), (x1, h1, z0), (x0, h1, z0)])
        quad(part, name, [(x0, h0, z0), (x0, h0, z1), (x0, h1, z1), (x0, h1, z0)])
        quad(part, name, [(x1, h0, z1), (x1, h0, z0), (x1, h1, z0), (x1, h1, z1)])

    def picture(part, name, x, h, z, lit=False, tile=None, size=None):
        """A picture hung facing the viewer, lower left corner at (x, h); its size follows its pixels."""
        image = bpy.data.images.load(str(PICTURES / f'{name}.png'), check_existing=True)
        w, t = size or (image.size[0] * 0.03, image.size[1] * 0.03)
        u, v = (w / (image.size[0] * 0.03), t / (image.size[1] * 0.03)) if tile else (1, 1)
        quad(part, ('lit:' if lit else 'pic:') + name, [(x, h, z), (x + w, h, z), (x + w, h + t, z), (x, h + t, z)],
             ((0, 0), (u, 0), (u, v), (0, v)))
        return w, t

    def frame(part, tone, x0, x1, h0, h1, z, thick=0.09, deep=0.08, bars=0):
        box(part, tone, x0, x1, h0, h0 + thick, z, z + deep)
        box(part, tone, x0, x1, h1 - thick, h1, z, z + deep)
        for i in range(bars + 2):
            x = x0 + (x1 - x0 - thick) * i / (bars + 1)
            box(part, tone, x, x + thick, h0, h1, z, z + deep)

    def wall(part, x0, x1, upper, lower=None, split=1.2):
        box(part, upper, x0, x1, split if lower else 0, WALL, -0.3, 0)
        if lower:
            box(part, lower, x0, x1, 0, split, -0.3, 0.02)
        box(part, '#15131a', x0, x1, 0, 0.12, 0, 0.05)
        box(part, '#3a3f58', x0, x1, WALL - 0.1, WALL, 0, 0.07)

    # 1. The stairs with slogan strips.
    p = '1 stairs'
    cream, olive = '#e6dcb6', '#b9b083'
    wall(p, 0, 1.5, cream, olive)
    wall(p, 6.3, 10, cream, olive)
    box(p, cream, 1.5, 6.3, 2.95, WALL, -0.3, 0)
    box(p, '#3a3f58', 1.5, 6.3, WALL - 0.1, WALL, 0, 0.07)
    for i in range(6):
        h, z = i * 0.17, -i * 0.29
        box(p, '#8f8a84', 1.5, 6.3, h, h + 0.17, z - 0.29, z)
        box(p, '#b9b4ab', 1.5, 6.3, h + 0.15, h + 0.175, z - 0.03, z + 0.02)
        picture(p, f'strip_{i}', 3.1, h + 0.01, z + 0.012)
    box(p, '#6f6a5c', 1.5, 6.3, 1.02, 1.5, -2.2, -1.75)
    for x in (1.62, 6.1):
        for i in range(4):
            box(p, '#b8c0cc', x, x + 0.07, i * 0.34, i * 0.34 + 0.9, -i * 0.58 - 0.07, -i * 0.58)
        box(p, '#d5dce6', x - 0.02, x + 0.09, 0.88, 0.95, -0.1, 0.02)
    picture(p, 'poster_note', 0.5, 1.5, 0.03)
    picture(p, 'poster_club', 6.8, 1.45, 0.03)
    picture(p, 'poster_note', 7.5, 1.55, 0.03)
    box(p, '#2c3040', 8.3, 8.98, 2.36, 2.86, 0, 0.12)
    picture(p, 'exit', 8.37, 2.4, 0.13, lit=True)

    # 2. The teal lobby: fire cabinets, the grey door, the lime board.
    p = '2 lobby'
    teal, mint, sky = '#2fb79e', '#b5e2da', '#57a5dd'
    wall(p, 10, 14, teal)
    for x in (10.7, 12.0):
        box(p, '#6f6c69', x - 0.03, x + 0.75, 0.52, 1.84, 0, 0.05)
        picture(p, 'cabinet', x, 0.55, 0.06)
    box(p, '#1c1c22', 12.95, 13.0, 0, 1.1, 0.5, 0.55)
    box(p, '#1c1c22', 13.35, 13.4, 0, 1.1, 0.5, 0.55)
    picture(p, 'poster_fest', 12.78, 0.95, 0.57)
    box(p, '#c22a30', 13.6, 13.8, 0, 0.5, 0.35, 0.55)
    box(p, '#1c1c22', 13.65, 13.75, 0.5, 0.6, 0.4, 0.5)
    wall(p, 14, 15.7, teal)
    box(p, '#a7a8ae', 14.15, 15.55, 0, 2.25, 0, 0.06)
    box(p, '#0c0e18', 14.65, 15.15, 1.35, 1.85, 0.06, 0.07)
    box(p, '#1a2238', 14.15, 15.55, 2.35, 2.8, 0, 0.04)
    box(p, '#dfe2ea', 14.28, 14.36, 0.98, 1.1, 0.06, 0.13)
    wall(p, 15.7, 20, mint)
    box(p, '#63b93c', 16.1, 19.7, 0.95, 2.45, 0, 0.05)
    for i, name in enumerate(('poster_stars', 'poster_code', 'poster_book', 'poster_sea')):
        picture(p, name, 16.35 + i * 0.84, 1.25, 0.06)
    box(p, sky, 20, 20.8, 0, WALL, -0.3, 0.4)
    box(p, '#15131a', 19.98, 20.82, 0, 0.12, 0.3, 0.44)

    # 3. The library.
    p = '3 library'
    tan = '#b98f6c'
    wall(p, 20.8, 25.3, tan)
    picture(p, 'slats', 20.8, 0.12, 0.03, tile=True, size=(4.5, 1.1))
    box(p, '#14151b', 21.2, 24.9, 1.3, 2.75, 0, 0.05)
    box(p, '#8fd0ae', 21.28, 24.82, 1.38, 2.67, 0.05, 0.06)
    for x, h, name in ((21.45, 1.55, 'poster_book'), (22.25, 1.75, 'poster_sea'), (23.05, 1.6, 'poster_club'), (23.7, 1.75, 'poster_note'), (24.25, 1.6, 'poster_note')):
        picture(p, name, x, h, 0.07)
    box(p, '#3c4a52', 22.2, 22.28, 0, 0.72, 0.3, 0.38)
    box(p, '#3c4a52', 23.9, 23.98, 0, 0.72, 0.3, 0.38)
    box(p, '#3c4a52', 22.2, 22.28, 0, 0.72, 0.95, 1.03)
    box(p, '#3c4a52', 23.9, 23.98, 0, 0.72, 0.95, 1.03)
    box(p, '#9fc9c4', 22.1, 24.08, 0.72, 0.8, 0.25, 1.08)
    picture(p, 'sign_return', 22.5, 0.82, 0.6)
    wall(p, 25.3, 28, tan)
    box(p, '#10352c', 25.6, 27.7, 0, 2.2, 0, 0.06)
    box(p, '#0a1a18', 26.62, 26.68, 0, 2.2, 0.06, 0.07)
    for x in (25.75, 26.8):
        box(p, '#16463a', x, x + 0.75, 1.0, 2.05, 0.06, 0.07)
    for x in (26.45, 26.77):
        box(p, '#c98f4a', x, x + 0.08, 0.85, 1.4, 0.07, 0.14)
    picture(p, 'sign_library', 25.95, 2.3, 0.04)
    wall(p, 28, 31, '#d9d3c2')
    box(p, '#3a3440', 28.2, 30.4, 0, 1.5, 0.02, 0.5)
    for h in (0.12, 0.6, 1.05):
        picture(p, 'books', 28.3, h, 0.51)
    picture(p, 'poster_fest', 28.9, 1.75, 0.03)
    box(p, '#b07a42', 24.55, 25.15, 0, 0.55, 0.15, 0.6)

    # 4. Benches under the dark windows, then the brick wall.
    p = '4 brick'
    wall(p, 31, 36, '#d9d3c2')
    for x in (31.4, 33.7):
        picture(p, 'night', x + 0.1, 1.35, 0.02, lit=True)
        frame(p, '#26262e', x, x + 2.0, 1.27, 2.45, 0.02, bars=1)
        box(p, '#6b5648', x - 0.1, x + 2.0, 0.42, 0.5, 0.2, 0.75)
        for leg in (x, x + 1.8):
            box(p, '#2b2b33', leg, leg + 0.07, 0, 0.42, 0.25, 0.7)
    wall(p, 36, 42, '#8f5a45')
    picture(p, 'brick', 36, 0.12, 0.03, tile=True, size=(6.0, 2.98))
    picture(p, 'sign_welcome', 36.5, 2.4, 0.05)
    box(p, '#2a2c36', 36.4, 38.5, 0, 2.25, 0.03, 0.08)
    for x in (36.55, 37.5):
        box(p, '#141a2a', x, x + 0.85, 0.15, 2.1, 0.08, 0.09)
    box(p, '#d4dae4', 37.38, 37.46, 0.9, 1.3, 0.09, 0.16)
    box(p, '#c8322f', 39.0, 39.35, 1.0, 1.45, 0.03, 0.25)
    picture(p, 'night', 39.9, 1.35, 0.05, lit=True)
    frame(p, '#e9eaf0', 39.8, 41.8, 1.27, 2.45, 0.05, bars=1)
    box(p, '#c22a30', 41.45, 41.65, 0, 0.5, 0.2, 0.4)

    # 5. Etched glass, the lit deer window, the music room.
    p = '5 glass'
    wall(p, 42, 48, '#d6d2cc')
    picture(p, 'etched', 42.4, 1.25, 0.03, lit=True)
    frame(p, '#aeb6c4', 42.35, 47.65, 1.18, 2.8, 0.03, bars=5)
    box(p, '#3f7a70', 45.0, 46.0, 0, 2.1, 0.03, 0.08)
    frame(p, '#aeb6c4', 44.95, 46.05, 0, 2.15, 0.06)
    picture(p, 'sign_council', 44.55, 2.32, 0.13)
    brown = '#5a352a'
    wall(p, 48, 49.7, brown)
    wall(p, 49.7, 52, brown)
    picture(p, 'deer', 48.1, 0.45, 0.03, lit=True, tile=True, size=(1.5, 2.4))
    frame(p, '#3d221b', 48.0, 49.7, 0.35, 2.95, 0.03, bars=1)
    box(p, '#7c3328', 50.1, 51.6, 0, 2.2, 0, 0.05)
    frame(p, '#e6d5bb', 50.3, 51.4, 0.2, 2.0, 0.05, thick=0.04, deep=0.01)
    picture(p, 'sign_music', 50.15, 2.32, 0.04)

    # 6. The lab: periwinkle wall, cream doors, a warm lamp.
    p = '6 lab'
    blue = '#7389cf'
    wall(p, 52, 54, blue)
    wall(p, 56.4, 60, blue)
    box(p, blue, 54, 56.4, 2.2, WALL, -0.3, 0)
    box(p, '#3a3f58', 54, 56.4, WALL - 0.1, WALL, 0, 0.07)
    box(p, '#050a14', 53.9, 56.5, 0, 2.25, -0.7, -0.6)
    picture(p, 'sign_lab', 53.4, 2.27, 0.05)
    frame(p, '#5d70b5', 53.88, 56.52, 0, 2.28, 0, thick=0.1, deep=0.07)
    picture(p, 'poster_code', 52.4, 1.2, 0.03)
    picture(p, 'poster_stars', 57.2, 1.2, 0.03)
    box(p, '#ffb060', 53.2, 53.36, 1.75, 2.0, 0.02, 0.16)
    for i in range(15):
        x = 54.0 + i * 0.17
        sag = 0.16 * (1 - ((i % 5) - 2) ** 2 / 4)
        box(p, ('glow:#ffd98a', 'glow:#ff8f8f', 'glow:#8fe8ff')[i % 3], x, x + 0.05, 2.1 - sag, 2.15 - sag, 0.09, 0.12)
    for name, x0, knob in (('DoorL', 54.0, 55.02), ('DoorR', 55.2, 55.3)):
        box(name, '#d9c69a', x0, x0 + 1.2, 0, 2.2, -0.06, 0)
        box(name, '#a08c62', x0 + 0.02, x0 + 1.18, 0.02, 0.1, 0, 0.01)
        picture(name, 'lab_window', x0 + 0.24, 1.05, 0.01, lit=True)
        frame(name, '#a08c62', x0 + 0.2, x0 + 1.0, 1.0, 1.95, 0.005, thick=0.05, deep=0.02)
        box(name, '#e8edf6', knob, knob + 0.08, 0.9, 1.0, 0, 0.07)

    # Ends of the corridor and the near edge.
    p = 'shell'
    box(p, '#1d2438', -0.3, 0, 0, WALL, -0.3, 9)
    box(p, '#1d2438', LENGTH, LENGTH + 0.3, 0, WALL, -0.3, 9)
    box(p, '#141a2b', -0.3, LENGTH + 0.3, 0, 0.3, 5.2, 9)
    box(p, '#44527a', -0.3, LENGTH + 0.3, 0.3, 0.33, 5.2, 5.26)

    # The broken projector cart that throws gold packets.
    p = 'Shooter'
    for x in (47.45, 48.7):
        for z in (1.8, 2.5):
            box(p, '#30343f', x, x + 0.08, 0, 0.6, z, z + 0.08)
    box(p, '#525a6c', 47.35, 48.88, 0.56, 0.66, 1.75, 2.65)
    box(p, '#c9ccd6', 47.5, 48.74, 0.66, 1.66, 1.85, 2.5)
    box(p, '#8d93a4', 47.5, 48.74, 0.66, 0.76, 2.5, 2.52)
    box(p, '#12141d', 47.6, 48.64, 0.8, 1.56, 2.5, 2.52)
    for side in (-1, 1):
        x = 48.12 + side * 0.24
        box('ShooterFace', 'glow:#ff2a50', x - 0.09, x + 0.09, 1.14, 1.32, 2.52, 2.53)
        box('ShooterFace', 'glow:#ff2a50', x - 0.09 - side * 0.06, x + 0.09 - side * 0.06, 1.35, 1.41, 2.52, 2.53)
    box('ShooterFace', 'glow:#ff2a50', 47.92, 48.32, 0.93, 0.99, 2.52, 2.53)

    for (part, name), (verts, faces, uvs) in parts.items():
        mesh = bpy.data.meshes.new(f'{part} {name}')
        mesh.from_pydata(verts, [], faces)
        layer = mesh.uv_layers.new(name='UVMap')
        for i, uv in enumerate(uvs):
            layer.data[i].uv = uv
        mesh.materials.append(material(name))
        mesh.update()
        group = bpy.data.collections.get(part)
        if not group:
            group = bpy.data.collections.new(part)
            bpy.context.scene.collection.children.link(group)
        group.objects.link(bpy.data.objects.new(f'{part}|{name}', mesh))
    (MODELS / 'source').mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / 'source' / 'hallway.blend'), relative_remap=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile()
    bpy.ops.export_scene.gltf(filepath=str(MODELS / 'hallway.glb'), export_format='GLB', export_image_format='NONE',
                              export_yup=True, export_animations=False, export_cameras=False, export_lights=False)
    print('hallway:', len(parts), 'parts,', sum(len(f) for _, f, _ in parts.values()), 'faces')


if __name__ == '__main__':
    if 'bpy' in sys.modules or '--background' in sys.argv:
        model()
    else:
        import subprocess
        PICTURES.mkdir(parents=True, exist_ok=True)
        paint()
        blender = os.environ.get('BLENDER', r'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe')
        subprocess.run([blender, '--background', '--python-exit-code', '1', '--python', str(Path(__file__).resolve())], check=True)
