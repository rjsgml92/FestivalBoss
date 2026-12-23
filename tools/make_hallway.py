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

    words('sign_library', '도서관', '#20180f', '#c9a07c', 3)
    words('sign_return', '도서반납', '#15151c', '#f4f1e6', 3)
    words('sign_print', '인쇄실', '#e9e6f4', '#5a5470', 3)
    words('sign_council', '학생회의실', '#30402c', '#e7f3dc', 4)
    words('sign_music', '음악실', '#f1dfc8', '#4a2a22', 4)

    # The lab's sign, with a circuit line running out of both ends.
    im, d = new(92, 26, '#7f95da')
    d.text((24, 7), '정보실', font=font, fill='#10152c')
    im2 = im.crop((22, 5, 64, 21)).resize((84, 32), Image.NEAREST)
    im, d = new(120, 34, '#7f95da')
    im.paste(im2, (18, 1))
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
    for i, (rim, dot) in enumerate((('#e2703a', '#d7322f'), ('#3b56c4', '#d7322f'), ('#8a4fc0', '#d7322f'),
                                     ('#4cab45', '#e9e9e9'))):
        im, d = new(66, 5, rim)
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
    poster('poster_book', 22, 32, '#6c3f2f', '#f3dcc0', [('polygon', [4, 18, 11, 13, 11, 19], '#fff2d8'), ('polygon', [18, 18, 11, 13, 11, 19], '#e4cda8')], 3)
    poster('poster_sea', 22, 32, '#4aa6d8', '#ffffff', [('polygon', [2, 20, 9, 11, 15, 20], '#2f7d55'), ('polygon', [10, 20, 15, 14, 19, 20], '#46a06a')], 4)
    poster('poster_note', 16, 22, '#f2efe4', '#55607c', [('rectangle', [4, 9, 11, 9], '#d8596b')], 5)
    poster('poster_club', 18, 26, '#ff9fb8', '#5a2040', [('ellipse', [5, 9, 12, 16], '#fff3f6')], 6)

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

    # Frosted glass with clear shapes cut out of it; every pane is different.
    frost, clear, edge = '#8fb3a9', '#3f5a55', '#a9c9c0'

    def glass(name, w, h, rings, bars, dots):
        im, d = new(w, h, frost)
        for y in range(0, h, 2):
            for x in range((y // 2) % 4, w, 4):
                d.point((x, y), fill='#95b8ae')
        for cx, cy, rx, ry, width in rings:
            d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=clear)
            d.ellipse([cx - rx + width, cy - ry + width, cx + rx - width, cy + ry - width], fill=frost)
            d.arc([cx - rx, cy - ry, cx + rx, cy + ry], 200, 290, fill=edge)
        for x0, y0, x1, y1, width in bars:
            d.line([(x0, y0), (x1, y1)], fill=clear, width=width)
        for x, y, r in dots:
            d.ellipse([x - r, y - r, x + r, y + r], fill=clear)
        d.line([(0, 0), (w, 0)], fill=edge)
        im.save(PICTURES / f'{name}.png')
    glass('glass_a', 33, 58, [(8, 11, 5, 5, 2), (10, 44, 6, 9, 2), (24, 42, 5, 7, 2)], [(16, 8, 27, 24, 2)], [(20, 6, 1), (24, 11, 1), (28, 16, 1), (25, 6, 1), (29, 11, 1), (17, 30, 1), (13, 27, 1), (20, 34, 1)])
    glass('glass_b', 33, 58, [(12, 40, 8, 11, 3)], [(3, 6, 17, 25, 2)], [(12, 5, 2), (17, 11, 2), (22, 17, 2), (19, 5, 2), (24, 11, 2), (29, 17, 2), (27, 40, 1), (24, 45, 1), (29, 46, 1), (27, 51, 1)])
    glass('glass_c', 33, 58, [(20, 18, 11, 12, 3), (7, 46, 4, 4, 2)], [(12, 54, 30, 36, 3), (18, 57, 32, 43, 1)], [(5, 6, 2), (6, 31, 1), (28, 34, 1)])
    glass('glass_door', 37, 76, [(18, 26, 13, 14, 3), (18, 26, 6, 7, 2)], [(6, 70, 20, 46, 2), (14, 72, 30, 48, 3)], [(6, 50, 2), (31, 44, 1), (28, 68, 2), (6, 8, 1)])
    glass('glass_plain', 65, 58, [], [], [])

    # The reflection of a tube on polished stone: one straight streak, ragged at the ends.
    im, d = new(18, 88, '#00000000')
    for y in range(88):
        end = min(y, 87 - y)
        for x in range(18):
            if x in (0, 17) and (x + y) % 2 or end < 16 and (x * 5 + y * 3) % 8 >= end // 2:
                continue
            d.point((x, y), fill=(214, 226, 255, 42 if 5 <= x <= 12 else 25))
    im.save(PICTURES / 'gleam.png')

    # Night outside.
    im, d = new(67, 45, '#101a44')
    for y in range(45):
        d.line([(0, y), (66, y)], fill=(16 + y, 26 + y, 68 + y * 2, 255))
    rng = random.Random(12)
    for _ in range(14):
        d.point((rng.randint(0, 66), rng.randint(0, 20)), fill='#dfe8ff')
    x = 0
    while x < 67:
        w, h = rng.randint(6, 11), rng.randint(6, 18)
        d.rectangle([x, 45 - h, x + w, 44], fill='#0a0e22')
        for yy in range(47 - h, 44, 3):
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
        if kind in ('shade', 'moon'):
            shader.inputs['Base Color'].default_value = linear('#05070f' if kind == 'shade' else '#9db8ff')
            shader.inputs['Alpha'].default_value = float(rest)
        elif kind in ('pic', 'lit', 'gleam'):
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

    # ---- building blocks
    LIP = 3.15

    def shade(part, x0, x1, z0, z1, alpha):
        """A soft dark patch on the floor: what stands here touches the ground."""
        quad(part, f'shade:{alpha}', [(x0, 0.006, z1), (x1, 0.006, z1), (x1, 0.006, z0), (x0, 0.006, z0)])

    def wall(part, x0, x1, upper, lower=None, split=1.2, holes=()):
        """A wall with real openings (x0, x1, h0, h1), so doors and windows can sit inside it."""
        cuts = sorted(holes)
        spans, at = [], x0
        for a, b, h0, h1 in cuts:
            spans.append((at, a, 0, LIP))
            spans.append((a, b, 0, h0))
            spans.append((a, b, h1, LIP))
            at = b
        spans.append((at, x1, 0, LIP))
        for a, b, h0, h1 in spans:
            if b - a < 0.005 or h1 - h0 < 0.005:
                continue
            for tone, lo, hi in ((lower, h0, min(h1, split)), (upper, max(h0, split), h1)) if lower else ((upper, h0, h1),):
                if hi > lo:
                    box(part, tone, a, b, lo, hi, -0.3, 0)
            if lower and h0 < split < h1:
                box(part, '#8f8862', a, b, split - 0.02, split + 0.02, 0, 0.015)
            if h0 == 0:
                box(part, '#15131a', a, b, 0, 0.14, 0, 0.06)
                box(part, '#4a506c', a, b, 0.14, 0.165, 0, 0.06)
        shade(part, x0, x1, 0, 0.35, 0.35)

    def lip(part, x0, x1):
        """The cut edge of the ceiling, one color all along."""
        box(part, '#1b2133', x0, x1, LIP, WALL, -0.3, 0.2)
        box(part, '#10131f', x0, x1, WALL, WALL + 0.01, -0.3, 0.2)
        box(part, '#39415c', x0, x1, LIP, LIP + 0.04, 0.2, 0.215)

    def tube(part, x, lit, mirrored=True):
        box(part, '#3a4158', x - 0.68, x + 0.68, 3.06, 3.15, 0.1, 0.26)
        box(part, 'glow:#e8f0ff' if lit else '#7f879b', x - 0.6, x + 0.6, 3.02, 3.09, 0.26, 0.29)
        if lit and mirrored:
            quad(part, 'gleam:gleam', [(x - 0.27, 0.004, 2.95), (x + 0.27, 0.004, 2.95), (x + 0.27, 0.004, 0.31), (x - 0.27, 0.004, 0.31)])

    def casing(part, tone, x0, x1, h1, wide=0.12, out=0.09):
        box(part, tone, x0 - wide, x0, 0, h1 + wide, -0.05, out)
        box(part, tone, x1, x1 + wide, 0, h1 + wide, -0.05, out)
        box(part, tone, x0, x1, h1, h1 + wide, -0.05, out)

    def sunk(part, x0, x1, h1, tone, trim, deep=0.22):
        """A door leaf set back in the wall, with its casing, sill and the shadow under the head."""
        box(part, tone, x0, x1, 0, h1, -deep - 0.05, -deep)
        casing(part, trim, x0, x1, h1)
        quad(part, 'shade:0.45', [(x0, 0.007, 0), (x1, 0.007, 0), (x1, 0.007, -deep), (x0, 0.007, -deep)])
        quad(part, 'shade:0.5', [(x0, h1 - deep - 0.16, -deep + 0.03), (x1, h1 - deep - 0.16, -deep + 0.03), (x1, h1, -deep + 0.03), (x0, h1, -deep + 0.03)])
        quad(part, 'shade:0.4', [(x0, 0, -deep + 0.02), (x0 + 0.09, 0, -deep + 0.02), (x0 + 0.09, h1, -deep + 0.02), (x0, h1, -deep + 0.02)])
        return -deep

    def pane(part, x0, x1, h0, h1, trim, deep=0.18, bars=1, rail=None):
        """A window set back in the wall: frame, sill, bars. Returns the depth of the glass."""
        box(part, trim, x0 - 0.08, x1 + 0.08, h0 - 0.08, h0, -deep, 0.1)
        frame(part, trim, x0, x1, h0, h1, -deep, thick=0.07, deep=0.07, bars=bars)
        if rail:
            box(part, trim, x0, x1, rail, rail + 0.06, -deep, -deep + 0.07)
        quad(part, 'shade:0.5', [(x0, h1 - deep - 0.12, -deep + 0.08), (x1, h1 - deep - 0.12, -deep + 0.08), (x1, h1, -deep + 0.08), (x0, h1, -deep + 0.08)])
        return -deep

    def fill(part, name, x0, x1, h0, h1, z, lit=False):
        quad(part, ('lit:' if lit else 'pic:') + name, [(x0, h0, z), (x1, h0, z), (x1, h1, z), (x0, h1, z)])

    def pillar(part, tone, side, x0, x1, out=0.45):
        box(part, tone, x0, x1, 0, LIP, -0.3, out)
        box(part, side, x0, x0 + 0.07, 0, LIP, out, out + 0.005)
        box(part, '#15131a', x0 - 0.01, x1 + 0.01, 0, 0.14, out, out + 0.03)
        shade(part, x0 - 0.06, x1 + 0.12, out, out + 0.22, 0.45)

    def extinguisher(part, x, z):
        shade(part, x - 0.1, x + 0.28, z, z + 0.24, 0.45)
        box(part, '#c22a30', x, x + 0.18, 0.04, 0.46, z, z + 0.16)
        box(part, '#ef6a62', x + 0.03, x + 0.06, 0.08, 0.42, z + 0.16, z + 0.165)
        box(part, '#f0ebe0', x + 0.03, x + 0.15, 0.2, 0.3, z + 0.165, z + 0.17)
        box(part, '#1c1c22', x + 0.05, x + 0.13, 0.46, 0.54, z + 0.04, z + 0.12)
        box(part, '#1c1c22', x + 0.13, x + 0.22, 0.49, 0.53, z + 0.05, z + 0.1)
        box(part, '#1c1c22', x + 0.19, x + 0.22, 0.2, 0.5, z + 0.05, z + 0.1)

    cream, olive, white, steel = '#e6dcb6', '#b9b083', '#d9d3c2', '#aeb6c4'

    # 1. Up the stairs with the slogan strips; the landing window behind.
    p = '1 stairs'
    wall(p, 0, 1.0, cream, olive)
    pillar(p, '#57a5dd', '#3b7db0', 1.0, 1.45)
    pillar(p, '#57a5dd', '#3b7db0', 6.2, 6.8)
    # Each step is a little narrower and darker than the one below, so the flight climbs away.
    for i, tread in enumerate(('#bdb7a9', '#a19c90', '#858177', '#6a675f')):
        h, z = i * 0.17, -i * 0.29
        x0, x1 = 1.45 + 0.18 * i, 6.2 - 0.18 * i
        box(p, '#4f4b45', x0, x1, h, h + 0.17, z - 0.29, z)
        quad(p, 'flat:' + tread, [(x0, h + 0.171, z), (x1, h + 0.171, z), (x1, h + 0.171, z - 0.29), (x0, h + 0.171, z - 0.29)])
        picture(p, f'strip_{i}', 2.85, h - 0.012, z + 0.02)
        for a, b in ((x0, x0 + 0.18), (x1 - 0.18, x1)):
            box(p, '#c9bf98', a, b, h + 0.17, LIP, z - 0.3, z - 0.29)
            box(p, '#1d1b22', a, b, h + 0.17, h + 0.3, z - 0.29, z - 0.28)
    box(p, '#5d5a53', 1.99, 5.66, 0.6, 0.68, -1.6, -1.16)
    box(p, '#8d8770', 1.99, 5.66, 0.68, 2.2, -1.7, -1.6)
    fill(p, 'night', 2.95, 4.7, 0.76, 1.24, -1.59, lit=True)
    frame(p, '#c4cad6', 2.9, 4.75, 0.7, 1.3, -1.59, thick=0.06, deep=0.04, bars=5)
    for side in (-1, 1):
        a, b = 3.825 + side * 2.15, 3.825 + side * 1.68
        quad(p, 'flat:#dfe6ee', [(a, 0.9, 0.02), (a + 0.07, 0.9, 0.02), (b + 0.06, 1.5, -1.1), (b, 1.5, -1.1)])
        box(p, '#c4cad6', a, a + 0.07, 0, 0.93, 0, 0.05)

    # 2. The teal wall at the top of the stairs.
    p = '2 lobby'
    teal, mint = '#2fb79e', '#b5e2da'
    wall(p, 6.8, 12.5, teal, holes=[(7.5, 8.22, 0.55, 1.81), (8.8, 9.52, 0.55, 1.81), (10.95, 12.35, 0, 2.2)])
    for x in (7.5, 8.8):
        fill(p, 'cabinet', x, x + 0.72, 0.55, 1.81, -0.05)
        frame(p, '#5f5c5a', x - 0.05, x + 0.77, 0.5, 1.86, 0, thick=0.05, deep=0.03)
    shade(p, 9.0, 9.8, 0.42, 0.68, 0.45)
    for x in (9.15, 9.6):
        box(p, '#1c1c22', x, x + 0.04, 0, 1.1, 0.5, 0.54)
        box(p, '#1c1c22', x - 0.04, x + 0.08, 0, 0.04, 0.47, 0.57)
    box(p, '#2a2c36', 9.03, 9.75, 0.92, 1.94, 0.52, 0.55)
    picture(p, 'poster_sea', 9.06, 0.95, 0.56)
    extinguisher(p, 10.1, 0.4)
    z = sunk(p, 10.95, 12.35, 2.2, '#a7a8ae', '#c3c6cc')
    box(p, '#0c0e18', 11.4, 11.9, 1.2, 1.7, z, z + 0.012)
    frame(p, '#7d7f88', 11.36, 11.94, 1.16, 1.74, z, thick=0.04, deep=0.02)
    box(p, '#e6e9f0', 11.08, 11.17, 0.86, 0.98, z, z + 0.07)
    wall(p, 12.5, 14.5, mint)
    picture(p, 'poster_note', 13.2, 1.35, 0.02)
    # First corner: a blue frame to walk through.
    pillar(p, '#57a5dd', '#3b7db0', 14.5, 15.3)
    box(p, '#3b7db0', 14.5, 15.3, 2.7, 2.76, 0.45, 0.47)
    box(p, '#4a4740', 14.84, 14.96, 0, 0.008, 0.47, 5.2)
    box(p, '#2c3040', 14.6, 15.2, 2.2, 2.66, 0.45, 0.55)
    picture(p, 'exit', 14.63, 2.22, 0.56, lit=True)

    # 3. The library side of the first corridor.
    p = '3 library'
    tan = '#b98f6c'
    wall(p, 15.3, 20.2, cream, olive, holes=[(15.7, 17.4, 0, 2.4), (18.6, 19.6, 0, 2.1)])
    z = sunk(p, 15.7, 17.4, 2.4, '#d8cc9f', '#c6ba8c', deep=0.12)
    box(p, '#a59a6f', 16.54, 16.56, 0, 2.4, z, z + 0.01)
    box(p, '#4a4636', 16.62, 16.7, 0.95, 1.05, z, z + 0.06)
    picture(p, 'poster_note', 15.92, 1.25, z + 0.02)
    picture(p, 'poster_club', 16.82, 1.2, z + 0.02)
    z = sunk(p, 18.6, 19.6, 2.1, '#8f9098', '#b9bcc4')
    box(p, '#161a28', 18.95, 19.3, 1.2, 1.65, z, z + 0.012)
    box(p, '#e6e9f0', 18.7, 18.78, 0.86, 0.98, z, z + 0.07)
    wall(p, 20.2, 28.0, tan, holes=[(25.6, 27.7, 0, 2.2)])
    picture(p, 'slats', 20.2, 0.165, 0.012, tile=True, size=(5.28, 2.98))
    box(p, '#14151b', 20.72, 24.68, 1.27, 2.73, 0, 0.09)
    box(p, '#8fd0ae', 20.8, 24.6, 1.35, 2.65, 0.09, 0.095)
    box(p, '#6fae8d', 20.8, 24.6, 2.55, 2.65, 0.095, 0.097)
    for x, name in ((21.05, 'poster_book'), (22.0, 'poster_stars'), (22.95, 'poster_club'), (23.8, 'poster_note')):
        picture(p, name, x, 1.55, 0.1)
    box(p, '#1a1614', 23.5, 24.3, 1.0, 1.1, 0.012, 0.02)
    shade(p, 22.85, 24.95, 0.1, 0.95, 0.45)
    for x in (22.95, 24.68):
        for zz in (0.12, 0.66):
            box(p, '#3c4a52', x, x + 0.07, 0, 0.7, zz, zz + 0.07)
    box(p, '#6f9c98', 23.0, 24.7, 0.35, 0.69, 0.64, 0.68)
    box(p, '#a9d6d0', 22.9, 24.8, 0.69, 0.74, 0.08, 0.76)
    box(p, '#7a4a30', 22.9, 24.8, 0.69, 0.74, 0.76, 0.77)
    picture(p, 'sign_return', 23.14, 0.74, 0.4)
    z = sunk(p, 25.6, 27.7, 2.2, '#23604f', '#8a6648')
    for x in (25.7, 26.7):
        box(p, '#17463a', x, x + 0.9, 0.12, 1.85, z, z + 0.01)
        quad(p, 'flat:#2c6b5b', [(x + 0.12, 0.5, z + 0.012), (x + 0.2, 0.5, z + 0.012), (x + 0.62, 1.7, z + 0.012), (x + 0.54, 1.7, z + 0.012)])
    box(p, '#071512', 26.64, 26.66, 0, 2.2, z, z + 0.015)
    for x in (26.5, 26.72):
        box(p, '#d99b52', x, x + 0.08, 0.7, 1.3, z, z + 0.09)
    picture(p, 'sign_library', 26.65 - 0.63, 2.38, 0.05)
    # Leaflet rack, bookcase with real shelves, then the dark windows over one long bench.
    wall(p, 28.0, 37.7, white, holes=[(x, x + 2.0, 1.25, 2.6) for x in (30.9, 33.2, 35.5)])
    shade(p, 28.05, 28.95, 0.4, 0.7, 0.45)
    box(p, '#8a5a30', 28.1, 28.9, 0, 0.5, 0.05, 0.48)
    box(p, '#b9803f', 28.1, 28.9, 0.5, 0.9, 0.05, 0.36)
    box(p, '#d39a55', 28.1, 28.9, 0.9, 1.25, 0.05, 0.22)
    for x, h, zz, tone in ((28.18, 0.55, 0.365, '#e8efe4'), (28.45, 0.55, 0.365, '#7fc0d8'), (28.66, 0.56, 0.365, '#f2d6a0'), (28.2, 0.93, 0.225, '#f0b7b0'), (28.52, 0.94, 0.225, '#eef2f6')):
        box(p, tone, x, x + 0.17, h, h + 0.24, zz, zz + 0.01)
    for x in (28.14, 28.42, 28.66):
        box(p, '#5a3819', x, x + 0.2, 0.1, 0.4, 0.48, 0.485)
    shade(p, 28.95, 30.5, 0.45, 0.72, 0.45)
    box(p, '#17141c', 29.0, 30.4, 0, 1.5, 0.02, 0.2)
    for x in (29.0, 29.68, 30.34):
        box(p, '#4a4352', x, x + 0.06, 0, 1.5, 0.2, 0.45)
    for h in (0.02, 0.5, 0.98, 1.46):
        box(p, '#5a5264', 29.0, 30.4, h, h + 0.05, 0.2, 0.46)
    for h in (0.07, 0.55, 1.03):
        picture(p, 'books', 29.06, h, 0.3, tile=True, size=(1.28, 0.36))
    for x, tone in ((29.15, '#e8efe4'), (29.5, '#7fc0d8'), (30.0, '#f2d6a0')):
        box(p, tone, x, x + 0.22, 1.51, 1.78, 0.25, 0.28)
    for x in (30.9, 33.2, 35.5):
        z = pane(p, x, x + 2.0, 1.25, 2.6, '#26262e', bars=1)
        fill(p, 'night', x, x + 2.0, 1.25, 2.6, z, lit=True)
        # Moonlight lies on the floor in front of each window.
        quad(p, 'moon:0.13', [(x + 0.35, 0.005, 3.0), (x + 2.35, 0.005, 3.0), (x + 2.0, 0.005, 1.1), (x, 0.005, 1.1)])
    shade(p, 30.8, 37.6, 0.15, 0.95, 0.5)
    for i in range(7):
        x = 30.85 + i * 0.94
        box(p, '#7a6352', x, x + 0.9, 0.4, 0.5, 0.2, 0.75)
        box(p, '#4c3b30', x, x + 0.9, 0.36, 0.48, 0.75, 0.76)
        if i % 2 == 0 or i == 6:
            box(p, '#9aa2b0', x + 0.1, x + 0.15, 0, 0.36, 0.68, 0.73)
            box(p, '#9aa2b0', x + 0.7, x + 0.75, 0, 0.36, 0.68, 0.73)
    pillar(p, '#b07a4e', '#7d5433', 37.7, 38.5)

    # 4. Second corner: the corridor ahead is a dark dead end; the way turns to the lab.
    p = '4 corner'
    box(p, '#6b675c', 38.5, 42.0, 0, 2.4, -1.5, -1.4)
    box(p, '#15131a', 38.5, 42.0, 0, 0.12, -1.4, -1.36)
    fill(p, 'night', 38.95, 40.85, 0.62, 1.5, -1.39, lit=True)
    frame(p, '#7a5433', 38.85, 40.95, 0.55, 1.58, -1.39, thick=0.08, deep=0.05, bars=2)
    box(p, '#5f4335', 41.36, 42.0, 0, LIP, -1.4, 0)
    picture(p, 'brick', 41.36, 0.14, 0.01, tile=True, size=(0.64, 3.0))
    box(p, '#15131a', 41.36, 42.0, 0, 0.14, 0, 0.06)
    shade(p, 38.5, 42.0, -1.4, -0.7, 0.5)
    shade(p, 38.5, 42.0, -0.7, 0, 0.3)
    pillar(p, steel, '#7b8496', 42.0, 42.4)
    box(p, '#4a4740', 42.14, 42.26, 0, 0.008, 0.48, 5.2)

    # 5. Frosted glass: the student council, the print room.
    p = '5 glass'
    low = '#d6d2cc'
    wall(p, 42.4, 50.4, low, holes=[(42.95, 44.05, 0, 2.3), (44.55, 47.0, 1.1, 2.85), (47.2, 48.2, 0, 2.3), (48.35, 50.3, 1.1, 2.85)])
    z = sunk(p, 42.95, 44.05, 2.3, '#86a89f', steel, deep=0.16)
    fill(p, 'glass_door', 42.95, 44.05, 0, 2.3, z + 0.01, lit=True)
    box(p, '#e8edf4', 43.85, 43.9, 0.8, 1.35, z, z + 0.08)
    picture(p, 'sign_council', 43.5 - 0.99, 2.44, 0.1)
    for i, name in enumerate(('glass_a', 'glass_b', 'glass_c')):
        picture(p, name, 44.55 + i * 0.817, 1.1, -0.12, lit=True, tile=True, size=(0.817, 1.74))
    pane(p, 44.55, 47.0, 1.1, 2.85, steel, deep=0.12, bars=2)
    z = sunk(p, 47.2, 48.2, 2.3, '#5f877d', steel, deep=0.16)
    box(p, '#7fa79c', 47.3, 48.1, 0.1, 2.0, z, z + 0.01)
    picture(p, 'poster_note', 47.45, 1.1, z + 0.02)
    box(p, '#1c1c22', 47.24, 47.32, 0.85, 1.15, z, z + 0.05)
    picture(p, 'sign_print', 47.7 - 0.62, 2.44, 0.1)
    fill(p, 'glass_plain', 48.35, 50.3, 1.1, 2.85, -0.12, lit=True)
    pane(p, 48.35, 50.3, 1.1, 2.85, steel, deep=0.12, bars=1)
    wall(p, 50.4, 51.4, '#aeb4c8')
    for i in range(8):
        box(p, '#8d94ac', 50.45 + i * 0.12, 50.48 + i * 0.12, 0.17, LIP, 0, 0.015)
    box(p, '#e8edf4', 50.78, 50.98, 1.15, 1.4, 0.015, 0.05)

    # 6. The lab, and the music room at the very end.
    p = '6 lab'
    blue = '#7389cf'
    wall(p, 51.4, 58.4, blue, holes=[(54.0, 56.4, 0, 2.2)])
    casing(p, '#5267ad', 54.0, 56.4, 2.2, wide=0.14, out=0.1)
    shade(p, 53.8, 56.6, 0, 0.3, 0.35)
    box(p, '#7f95da', 53.3, 57.1, 2.42, 3.5, 0, 0.24)
    box(p, '#4a5ea3', 53.3, 57.1, 2.36, 2.42, 0, 0.24)
    picture(p, 'sign_lab', 55.2 - 1.8, 2.42, 0.25)
    box(p, '#0b2a40', 54.0, 56.4, 0, 2.2, -0.9, -0.85)
    fill(p, 'lab_window', 54.15, 55.15, 0.35, 1.3, -0.84, lit=True)
    fill(p, 'lab_window', 55.25, 56.25, 0.35, 1.3, -0.84, lit=True)
    for i in range(17):
        x = 53.9 + i * 0.16
        sag = 0.14 * (1 - ((i % 4) - 2) ** 2 / 4)
        box(p, ('glow:#ffd98a', 'glow:#ff8f8f', 'glow:#8fe8ff')[i % 3], x, x + 0.05, 2.3 - sag, 2.35 - sag, 0.12, 0.14)
    for name, x0, knob in (('DoorL', 54.0, 55.04), ('DoorR', 55.2, 55.28)):
        box(name, '#e0cda0', x0, x0 + 1.2, 0, 2.2, -0.24, -0.2)
        box(name, '#b39c6c', x0, x0 + 0.05, 0, 2.2, -0.2, -0.19)
        box(name, '#b39c6c', x0 + 1.15, x0 + 1.2, 0, 2.2, -0.2, -0.19)
        for h0, h1 in ((0.12, 0.8),):
            frame(name, '#b39c6c', x0 + 0.18, x0 + 1.02, h0, h1, -0.2, thick=0.04, deep=0.01)
        fill(name, 'lab_window', x0 + 0.25, x0 + 0.95, 0.95, 1.77, -0.195, lit=True)
        frame(name, '#a08c62', x0 + 0.2, x0 + 1.0, 0.9, 1.82, -0.2, thick=0.05, deep=0.03)
        box(name, '#f0f4fa', knob, knob + 0.09, 0.78, 0.88, -0.2, -0.12)
        quad(name, 'shade:0.4', [(x0, 1.86, -0.16), (x0 + 1.2, 1.86, -0.16), (x0 + 1.2, 2.2, -0.16), (x0, 2.2, -0.16)])
    box(p, '#4a3a2a', 57.4, 57.56, 1.65, 1.78, 0, 0.1)
    box(p, 'glow:#ffb868', 57.41, 57.55, 1.78, 2.0, 0.02, 0.14)
    box(p, '#4a5a94', 57.66, 58.3, 1.1, 2.0, 0, 0.05)
    picture(p, 'poster_note', 57.74, 1.2, 0.06)
    brown = '#5a352a'
    wall(p, 58.4, 60.0, brown, holes=[(58.65, 59.75, 0, 2.1)])
    z = sunk(p, 58.65, 59.75, 2.1, '#7c3328', '#3d221b')
    frame(p, '#e6d5bb', 58.8, 59.6, 0.2, 1.7, z, thick=0.03, deep=0.01)
    picture(p, 'sign_music', 59.2 - 0.66, 2.36, 0.04)

    # The cut ceiling with its tubes: a few still burn.
    p = 'ceiling'
    lip(p, 0, 53.3)
    lip(p, 57.1, LENGTH)
    for x, lit, mirrored in ((9.9, False, False), (13.4, True, True), (18.0, False, False), (22.6, True, True), (28.5, True, False),
                             (31.9, True, False), (36.4, False, False), (45.5, True, False), (49.4, False, False), (52.2, True, True)):
        tube(p, x, lit, mirrored)

    # Ends of the corridor and the near edge.
    p = 'shell'
    box(p, '#1b2133', -0.3, 0, 0, WALL, -0.3, 9)
    box(p, '#1b2133', LENGTH, LENGTH + 0.3, 0, WALL, -0.3, 9)
    box(p, '#10131f', -0.3, LENGTH + 0.3, 0, 0.3, 5.2, 9)
    box(p, '#39415c', -0.3, LENGTH + 0.3, 0.3, 0.33, 5.2, 5.26)

    # The broken projector cart that throws gold packets: not in the real corridor, it is the parry lesson.
    p = 'Shooter'
    shade(p, 47.3, 49.0, 1.7, 2.85, 0.5)
    for x in (47.45, 48.7):
        for z in (1.8, 2.5):
            box(p, '#30343f', x, x + 0.08, 0, 0.6, z, z + 0.08)
    box(p, '#525a6c', 47.35, 48.88, 0.56, 0.66, 1.75, 2.65)
    box(p, '#383d4c', 47.35, 48.88, 0.56, 0.66, 2.65, 2.66)
    box(p, '#4a5060', 47.5, 48.74, 0.66, 1.66, 1.85, 2.5)
    box(p, '#b4b9c6', 47.5, 48.74, 0.66, 1.66, 2.5, 2.51)
    box(p, '#7d8496', 47.5, 48.74, 0.66, 0.78, 2.51, 2.52)
    for i in range(4):
        box(p, '#23262f', 47.7 + i * 0.24, 47.86 + i * 0.24, 1.665, 1.67, 2.0, 2.3)
    box(p, '#12141d', 47.6, 48.64, 0.84, 1.56, 2.51, 2.53)
    for side in (-1, 1):
        x = 48.12 + side * 0.24
        box('ShooterFace', 'glow:#ff2a50', x - 0.09, x + 0.09, 1.14, 1.32, 2.53, 2.54)
        box('ShooterFace', 'glow:#ff2a50', x - 0.09 - side * 0.06, x + 0.09 - side * 0.06, 1.35, 1.41, 2.53, 2.54)
    box('ShooterFace', 'glow:#ff2a50', 47.92, 48.32, 0.93, 0.99, 2.53, 2.54)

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
