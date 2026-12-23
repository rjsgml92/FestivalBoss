"""Models the dark school corridor on the way to the computer lab.

    python tools/make_hallway.py

1. Paints the small pixel pictures (signs, posters, brick, etched glass) into assets/sprites/hall/.
2. Runs Blender on this same file, which writes assets/models/source/hallway.blend (open this one to edit
   by hand) and assets/models/hallway.glb (what the game loads; pictures are matched by name).

Set BLENDER to the program's path if it is not in the usual place. Everything is original: the
layout follows a walk through the school, the posters are made up, and no photo is used.

The plan, in meters (X east, Z south; the game always looks north):

           music
          +-----+                    Z -18
     room |     > LAB                the lab's corridor, X -5.2..0, walked north;
     class|     > print room         its doors are on the right-hand wall, in the real order
          |     > council
    ------+     +---- glass ---- doors ---- teal wall ----
      first corridor, Z 0..5.2, walked west
    ------------------------- library ------------------+ stairs +-----------------
                                                        | up     |

A side wall is seen edge-on, so it is cut low: its rooms show behind it, the door frames stand up
from it, and the name signs stick out into the corridor like the real ones.

Each wall is drawn in its own space: x along it, h up, z out of it toward the viewer. Parts are named
N_ (walls) and L_ (floors and low things). One picture pixel is 3 cm.
"""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PICTURES = ROOT / 'assets' / 'sprites' / 'hall'
MODELS = ROOT / 'assets' / 'models'
WALL = 3.5
DEEP = 5.2  # how wide both corridors are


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

    words('sign_library', '도서관', '#20180f', '#e9d3a8', 3)
    words('sign_return', '도서반납', '#15151c', '#f4f1e6', 3)
    words('sign_print', '인쇄실', '#e9e6f4', '#5a5470', 3)
    words('sign_council', '학생회의실', '#30402c', '#e7f3dc', 4)
    words('sign_music', '음악실', '#f1dfc8', '#4a2a22', 4)
    words('sign_way', '정보실 ↑', '#10152c', '#8ff0e0', 4)
    words('sign_counsel', '상담실', '#f3e6d2', '#5a3424', 4)
    words('sign_career', '커리어룸', '#f4f0ff', '#6a5a92', 4)

    # The lab as it looks in the fight: code on every screen, the night in the windows.
    def code(name, w, h, seed, ink, step):
        im, d = new(w, h, '#061826')
        rng = random.Random(seed)
        for y in range(2, h - 2, step):
            x, end = 2 + rng.randint(0, 3) * 2, rng.randint(w // 3, w - 3)
            while x < end:
                n = rng.randint(2, 6)
                d.line([(x, y), (min(w - 3, x + n - 1), y)], fill=ink if rng.random() > 0.15 else '#ff6b8b')
                x += n + 1
        im.save(PICTURES / f'{name}.png')
    for i in range(3):
        code(f'code_{i}', 22, 14, i + 5, '#7fe8ff', 2)
    code('code_big', 110, 48, 3, '#4cc9e8', 3)
    im, d = new(46, 55, '#0b1236')
    rng = random.Random(7)
    for y in range(55):
        u = (y / 55) ** 2
        d.line([(0, y), (45, y)], fill=tuple(round(a + (b - a) * u) for a, b in zip((11, 18, 54), (51, 69, 138))))
    x = 0
    while x < 46:
        w, h = rng.randint(4, 9), rng.randint(8, 20)
        d.rectangle([x, 55 - h, x + w - 1, 54], fill='#080b1c')
        for yy in range(56 - h, 54, 3):
            for xx in range(x + 1, x + w - 1, 2):
                if rng.random() < 0.35:
                    d.point([xx, yy], fill='#ffd27a')
        x += w + rng.randint(0, 2)
    for y in range(3, 26, 4):
        d.line([(0, y), (45, y)], fill='#8b97b4')
        d.line([(0, y + 1), (45, y + 1)], fill='#4a5678')
    im.save(PICTURES / 'night.png')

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
                                     ('#4cab45', '#e9e9e9'), ('#3fa5d8', '#e9e9e9'), ('#dd3b58', '#f3d9dd'))):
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

    # Yellow dotted paving at the head of the stairs.
    im, d = new(10, 10, '#d9a83c')
    for y in (2, 7):
        for x in (2, 7):
            d.rectangle([x - 1, y - 1, x, y], fill='#f3cf6c')
    im.save(PICTURES / 'dots.png')

    # Brick: rows of warm blocks with dark joints (tiles every 32 x 24 pixels).
    im, d = new(64, 48, '#4c352c')
    rng = random.Random(9)
    for row in range(12):
        for col in range(-1, 9):
            x = col * 8 + (4 if row % 2 else 0)
            d.rectangle([x, row * 4, x + 6, row * 4 + 2], fill=rng.choice(['#b98364', '#c99a78', '#a66e52', '#d8b08c', '#8f5a45']))
    im.save(PICTURES / 'brick.png')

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
    glass('glass_d', 33, 58, [(24, 12, 6, 6, 2)], [(4, 30, 20, 6, 4), (6, 44, 28, 14, 4), (10, 54, 30, 28, 3)], [(6, 10, 2), (27, 46, 2), (22, 52, 1)])
    glass('glass_e', 33, 58, [(11, 14, 8, 10, 3), (22, 42, 8, 8, 3), (22, 42, 3, 3, 1)], [(22, 6, 30, 20, 3), (3, 50, 12, 36, 3)], [(5, 32, 1), (9, 30, 1), (28, 27, 2)])
    glass('glass_f', 33, 58, [(8, 48, 5, 6, 2)], [(3, 24, 14, 4, 4), (10, 34, 28, 6, 4), (17, 44, 31, 24, 4)], [(26, 50, 2), (20, 52, 1), (30, 44, 1), (4, 34, 1)])
    glass('glass_plain', 65, 58, [], [], [])

    # Book spines, for the shelves seen inside the library.
    im, d = new(64, 12, '#2c2430')
    rng = random.Random(3)
    x = 0
    while x < 63:
        w, h = rng.randint(2, 4), rng.randint(8, 11)
        d.rectangle([x, 12 - h, x + w - 1, 11], fill=rng.choice(['#b0574f', '#5478ad', '#c2a04f', '#5c9468', '#d8d0c0', '#7c5a9c']))
        d.point((x + w // 2, 12 - h + 2), fill='#f0e8d8')
        x += w + (1 if rng.random() < 0.25 else 0)
    im.save(PICTURES / 'books.png')

    # A4 sheets: a notice, and one with a picture.
    for name, band, seed in (('sheet_a', '#8b93a8', 21), ('sheet_b', '#c06a5a', 22)):
        im, d = new(7, 10, '#eceff4')
        d.line([(1, 1), (5, 1)], fill=band)
        rng = random.Random(seed)
        for y in range(3, 9, 2 if seed == 21 else 3):
            d.line([(1, y), (rng.randint(3, 5), y)], fill='#a9b0c0')
        im.save(PICTURES / f'{name}.png')

    # The reflection of a tube on polished stone: one straight streak, fainter toward its ends.
    im, d = new(18, 88, '#00000000')
    for inset, alpha in ((0, 9), (6, 17), (14, 25)):
        d.rectangle([0, inset, 17, 87 - inset], fill=(214, 226, 255, alpha))
        d.rectangle([5, inset + 3, 12, 84 - inset], fill=(214, 226, 255, alpha + 15))
    im.save(PICTURES / 'gleam.png')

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

    # Inside the lab, seen through the door windows: monitors in the dark.
    im, d = new(24, 28, '#0d2038')
    for y in (6, 16):
        for x in (2, 13):
            d.rectangle([x, y, x + 8, y + 5], fill='#58dcff')
            d.line([(x + 1, y + 2), (x + 5, y + 2)], fill='#0d3b55')
            d.line([(x + 1, y + 4), (x + 6, y + 4)], fill='#0d3b55')
    im.save(PICTURES / 'lab_window.png')

    # The bugs: broken error windows that grew legs. One sheet each, five cels side by side:
    # two of a scuttle, hurt, winding up, on its back.
    ink, red, dark, eye = '#160713', '#ff2a50', '#3a0f26', '#fff1b8'

    def bug(name, w, h, big):
        cw, ch = w + 28 + (8 if big else 0), h + 16 + (8 if big else 0)
        sheet = Image.new('RGBA', (cw * 5, ch), '#00000000')
        for cel in range(5):
            im, d = new(cw, ch, '#00000000')
            x0, y0 = (cw - w) // 2, ch - h - 7
            x1, y1 = x0 + w - 1, y0 + h - 1
            lift = {0: 0, 1: 1, 2: 1, 3: 2, 4: 0}[cel]
            y0, y1 = y0 - lift, y1 - lift
            # Three jointed legs a side; the pairs swap between the two cels.
            for side in (-1, 1):
                for k in range(3):
                    up = (k + cel) % 2 if cel < 2 else 0
                    hip = (x0 + 2 if side < 0 else x1 - 2, y1 - 3 - k * (h // 5))
                    knee = (hip[0] + side * (6 + 2 * k), hip[1] - 6 - up * 2)
                    foot = (hip[0] + side * (9 + 3 * k + up), ch - 2 - k * 2 - up * 3)
                    d.line([hip, knee, foot], fill=ink, width=4 if big else 3)
                    d.line([hip, knee, foot], fill='#b01a3c', width=2 if big else 1)
                    d.point(foot, fill='#ff8a9c')
            # Feelers with burning tips, bent back while it winds up.
            for side in (-1, 1):
                root = (x0 + w // 3 if side < 0 else x1 - w // 3, y0)
                tip = (root[0] + side * (7 if cel == 3 else 3), y0 - (3 if cel == 3 else 6) - (2 if big else 0))
                d.line([root, tip], fill=ink, width=3)
                d.line([root, tip], fill='#b01a3c')
                d.rectangle([tip[0] - 1, tip[1] - 1, tip[0] + 1, tip[1] + 1], fill='#ff8a5c')
            # The window itself: rim, title bar, dark glass.
            d.rounded_rectangle([x0 - 1, y0 - 1, x1 + 1, y1 + 1], 3, fill=ink)
            d.rounded_rectangle([x0, y0, x1, y1], 2, fill='#8d1734')
            bar = 9 if big else 6
            d.rectangle([x0 + 1, y0 + 1, x1 - 1, y0 + bar - 1], fill=red)
            d.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill='#ff8a9c')
            for k in range(3):
                d.rectangle([x1 - 5 - k * 5, y0 + 3, x1 - 3 - k * 5, y0 + (6 if big else 4)], fill='#ffe3e6' if k == 0 else '#b01a3c')
            gx0, gy0, gx1, gy1 = x0 + 2, y0 + bar + 1, x1 - 2, y1 - 2
            d.rectangle([gx0, gy0, gx1, gy1], fill=dark)
            for y in range(gy0 + 1, gy1, 3):
                d.line([(gx0, y), (gx1, y)], fill='#4a1531')
            mx, my = (gx0 + gx1) // 2, (gy0 + gy1) // 2 - (2 if big else 1)
            s = 2 if big else 1
            if cel == 4:
                # Switched off: two flat lines where the eyes were.
                for side in (-1, 1):
                    cx = mx + side * 6 * s
                    d.line([(cx - 3 * s, my + s), (cx + 3 * s, my + s)], fill='#8d5a68', width=s)
            elif cel == 2:
                for side in (-1, 1):
                    cx = mx + side * 6 * s
                    d.line([(cx - 2 * s, my - 2 * s), (cx + 2 * s, my + 2 * s)], fill=eye, width=s)
                    d.line([(cx - 2 * s, my + 2 * s), (cx + 2 * s, my - 2 * s)], fill=eye, width=s)
            else:
                glow = '#ffd35a' if cel == 3 else eye
                for side in (-1, 1):
                    cx = mx + side * 6 * s
                    d.polygon([(cx - 3 * s, my if side > 0 else my - 2 * s), (cx + 3 * s, my - 2 * s if side > 0 else my), (cx + 3 * s, my + 2 * s), (cx - 3 * s, my + 2 * s)], fill=glow)
                    d.rectangle([cx - side * s - s // 2, my, cx - side * s + s // 2, my + 2 * s], fill=ink)
            ty = gy1 - 3 * s
            for k in range(-4, 4):
                d.line([(mx + k * 2 * s, ty + (k % 2) * 2 * s), (mx + (k + 1) * 2 * s, ty + ((k + 1) % 2) * 2 * s)], fill='#5d1a34' if cel == 4 else red, width=s)
            if big:
                for side in (-1, 1):
                    horn = x0 + 3 if side < 0 else x1 - 3
                    d.polygon([(horn - 3, y0), (horn + 3, y0), (horn + side * 5, y0 - 8)], fill=ink)
                    d.polygon([(horn - 2, y0), (horn + 2, y0), (horn + side * 4, y0 - 6)], fill='#ff8a5c')
                d.line([(x0 + 6, y1), (x0 + 11, y1 - 8), (x0 + 8, y1 - 13)], fill='#ff8a5c')
            if cel == 2:
                px = im.load()
                for y in range(ch):
                    for x in range(cw):
                        r, g, b_, a_ = px[x, y]
                        if a_:
                            px[x, y] = ((r + 510) // 3, (g + 510) // 3, (b_ + 510) // 3, a_)
            if cel == 4:
                im = im.transpose(Image.FLIP_TOP_BOTTOM)
            sheet.paste(im, (cel * cw, 0))
        sheet.save(PICTURES / f'{name}.png')
    bug('bug', 30, 24, False)
    bug('bug_big', 56, 44, True)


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
        if kind == 'floor':
            shader.inputs['Base Color'].default_value = linear('#8d887c' if rest == 'stone' else '#4d4f59')
        elif kind in ('shade', 'moon', 'gloss', 'frost', 'spill'):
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

    here = {'back': 0.0, 'shift': 0.0, 'mirror': None}

    def stand(back=0.0, shift=0.0, mirror=None):
        """What follows stands on the wall line Z = back, moved along it by `shift`, or laid out from
        right to left with x measured from `mirror` (pictures keep reading left to right)."""
        here.update(back=back, shift=shift, mirror=mirror)

    def quad(part, name, corners, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
        verts, faces, uvs = parts.setdefault((part, name), ([], [], []))
        n = len(verts)
        if here['mirror'] is None:
            corners = [(x + here['shift'], h, z) for x, h, z in corners]
        else:
            corners = [(here['mirror'] - corners[i][0], *corners[i][1:]) for i in (1, 0, 3, 2)]
        corners = [(x, h, z + here['back']) for x, h, z in corners]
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

    def open_spans(x0, x1, cuts):
        at = x0
        for a, b, *_ in sorted(cuts):
            if a > at:
                yield at, a
            at = b
        if x1 > at:
            yield at, x1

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
        for h0, h1, alpha in ((LIP - 0.12, LIP, 0.3), (LIP - 0.3, LIP - 0.12, 0.14)):
            for a, b in open_spans(x0, x1, [c for c in cuts if c[3] > h0]):
                quad(part, f'shade:{alpha}', [(a, h0, 0.018), (b, h0, 0.018), (b, h1, 0.018), (a, h1, 0.018)])
        for a, b in open_spans(x0, x1, [c for c in cuts if c[2] < 0.4]):
            quad(part, 'shade:0.12', [(a, 0.165, 0.018), (b, 0.165, 0.018), (b, 0.42, 0.018), (a, 0.42, 0.018)])
        shade(part, x0, x1, 0, 0.14, 0.35)
        shade(part, x0, x1, 0.14, 0.42, 0.2)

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

    def switch(part, x, h=1.2, wide=0.12):
        box(part, '#eef0f2', x, x + wide, h, h + 0.15, 0, 0.025)
        box(part, '#b9bec8', x + 0.03, x + wide - 0.03, h + 0.03, h + 0.12, 0.025, 0.032)

    def outlet(part, x):
        box(part, '#e6e8ec', x, x + 0.18, 0.3, 0.42, 0, 0.025)
        for k in (0.03, 0.12):
            box(part, '#5a5f6c', x + k, x + k + 0.03, 0.345, 0.375, 0.025, 0.03)

    def fittings(part, x0, x1, h1, z, hand, vent=True, closer=True):
        """What makes a slab a door: kick plate, vent, closer arm, hinges and a lever on its plate."""
        box(part, '#8a909c', x0 + 0.06, x1 - 0.06, 0.04, 0.2, z, z + 0.012)
        if vent:
            box(part, '#5f6470', x0 + 0.25, x1 - 0.25, 0.32, 0.6, z, z + 0.01)
            for k in range(4):
                box(part, '#a2a8b4', x0 + 0.27, x1 - 0.27, 0.345 + k * 0.065, 0.375 + k * 0.065, z + 0.01, z + 0.03)
        if closer:
            box(part, '#6c727e', x0 + 0.12, x0 + 0.42, h1 - 0.3, h1 - 0.21, z, z + 0.08)
            box(part, '#8f96a2', x0 + 0.3, x0 + 0.62, h1 - 0.21, h1 - 0.18, z + 0.03, z + 0.1)
        a, b = (x1 - 0.2, x1 - 0.12) if hand > 0 else (x0 + 0.12, x0 + 0.2)
        box(part, '#c9ced8', a, b, 0.84, 1.08, z, z + 0.02)
        box(part, '#eef2f8', min(a, b - 0.17) if hand > 0 else a, b if hand > 0 else a + 0.17, 0.96, 1.0, z + 0.05, z + 0.08)
        for h in (0.35, h1 - 0.45):
            box(part, '#7a808c', *((x0, x0 + 0.03) if hand > 0 else (x1 - 0.03, x1)), h, h + 0.12, z, z + 0.03)

    def camera(part, x):
        box(part, '#d8dce4', x, x + 0.1, 2.86, 2.96, 0, 0.12)
        box(part, '#eef0f4', x - 0.12, x + 0.16, 2.72, 2.86, 0.1, 0.3)
        box(part, '#10131c', x - 0.07, x + 0.03, 2.75, 2.83, 0.3, 0.31)
        box(part, 'glow:#ff3a4a', x + 0.09, x + 0.12, 2.8, 2.83, 0.3, 0.31)

    def extinguisher(part, x, z):
        shade(part, x - 0.1, x + 0.28, z, z + 0.24, 0.45)
        box(part, '#c22a30', x, x + 0.18, 0.04, 0.46, z, z + 0.16)
        box(part, '#ef6a62', x + 0.03, x + 0.06, 0.08, 0.42, z + 0.16, z + 0.165)
        box(part, '#f0ebe0', x + 0.03, x + 0.15, 0.2, 0.3, z + 0.165, z + 0.17)
        box(part, '#1c1c22', x + 0.05, x + 0.13, 0.46, 0.54, z + 0.04, z + 0.12)
        box(part, '#1c1c22', x + 0.13, x + 0.22, 0.49, 0.53, z + 0.05, z + 0.1)
        box(part, '#1c1c22', x + 0.19, x + 0.22, 0.2, 0.5, z + 0.05, z + 0.1)

    cream, olive, white, steel = '#e6dcb6', '#b9b083', '#d9d3c2', '#aeb6c4'

    def floor(x0, x1, z0, z1, h=0.0):
        quad('L_floor', 'floor:stone', [(x0, h, z1), (x1, h, z1), (x1, h, z0), (x0, h, z0)])

    def mass(x0, x1, z0, z1):
        """What is cut away toward the viewer: a dark low block with a light edge."""
        box('L_mass', '#10131f', x0, x1, 0, 0.3, z0, z1)
        box('L_mass', '#39415c', x0, x1, 0.3, 0.33, z0, z0 + 0.06)
        box('L_mass', '#39415c', x0, x0 + 0.06, 0.3, 0.33, z0, z1)
        box('L_mass', '#39415c', x1 - 0.06, x1, 0.3, 0.33, z0, z1)

    # 1. The floors, and what the viewer looks over.
    stand()
    STEP, RISE, DOWN = 0.3, 0.17, 8
    up0, up1 = 17.0, 21.4            # the stairs
    lib0, lib1 = 8.6, 10.7           # the library door
    END = -18.0                      # the far end of the lab's corridor
    LAB = (-14.4, -12.0)             # the lab's double door on the right-hand wall
    landing = DEEP + STEP * (DOWN - 1)
    floor(-15.0, 25.5, -0.3, DEEP)
    floor(-DEEP, 0.3, END - 0.3, -0.3)
    floor(lib0, lib1, DEEP, 5.5)
    floor(up0, up1, landing, 10.4, -RISE * DOWN)
    mass(-15.0, -1.6, DEEP, 15)
    mass(-1.6, lib0, DEEP, 5.5)
    mass(lib1, 15.4, DEEP, 5.5)
    mass(15.4, up0, DEEP, 15)
    mass(up1, 27.0, DEEP, 15)
    mass(up0, up1, 11.7, 15)
    # Left of the lab's corridor: counselling, the career room, a class room. Right: the print
    # room, then the lab, which is the room of the fight at its full size (classroom.gd).
    COUNSEL, CAREER, LAST = (-4.8, -3.6), (-7.8, -6.5), (-17.2, -16.2)   # the doors on the left
    LAB_NEAR = -9.7                                                      # the lab's near wall
    mass(-15.0, -10.2, END - 5.0, -0.02)
    mass(-10.2, -DEEP - 0.25, -0.32, -0.02)
    mass(-10.2, -DEEP - 0.25, -5.5, -5.3)
    mass(-10.2, -DEEP, END - 5.0, END + 0.3)
    mass(0.3, 27.0, -3.9, -0.02)
    mass(6.2, 27.0, LAB_NEAR + 0.4, -3.9)
    mass(0.3, 27.0, LAB_NEAR, LAB_NEAR + 0.4)
    mass(17.0, 27.0, END - 5.0, LAB_NEAR)
    mass(0.0, 17.0, END - 5.0, END + 0.3)

    def low(tone, x0, x1, z0, z1):
        """A side wall, cut low, in the color it has in the school."""
        box('L_rooms', tone, x0, x1, 0, 0.42, z0, z1)
        box('L_rooms', '#15131a', x0 - 0.03, x1 + 0.03, 0, 0.13, z0, z1)
    for tone, z0, z1 in (('#aeb6c4', -0.95, -0.02), ('#8fb0a8', -5.2, -2.05), ('#8fb0a8', LAB_NEAR, -6.2), ('#8296dc', LAB[1], LAB_NEAR), ('#8296dc', END, LAB[0])):
        low(tone, 0.0, 0.3, z0, z1)
    for tone, z0, z1 in (('#24322f', COUNSEL[1], -0.02), ('#6a4029', CAREER[1], COUNSEL[0]), ('#6a4029', LAST[1], CAREER[0]), ('#6a4029', END, LAST[0])):
        low(tone, -DEEP - 0.25, -DEEP, z0, z1)

    def gate(part, tone, z0, z1, h, x0=-0.02, x1=0.2, thick=0.14):
        """A door frame in the right-hand wall: two posts and the head between them."""
        box(part, tone, x0, x1, 0, h + thick, z1, z1 + thick)
        box(part, tone, x0, x1, 0, h + thick, z0 - thick, z0)
        box(part, tone, x0, x1, h, h + thick, z0, z1)

    def blade(part, name, w, t, h, z, rim, root=0.0):
        """A name sign sticking out of the right-hand wall, facing whoever walks up the corridor."""
        box(part, rim, root - w - 0.16, root, h - 0.06, h + t + 0.06, z - 0.05, z)
        picture(part, name, root - w - 0.1, h, z + 0.01, lit=True, size=(w, t))

    # Two plants, a stack of paper boxes by the print room.
    for xx, zz in ((-4.95, -1.0), (-0.75, -17.3)):
        shade('L_library', xx - 0.1, xx + 0.6, zz - 0.05, zz + 0.55, 0.45)
        box('L_library', '#b06a45', xx, xx + 0.42, 0, 0.42, zz, zz + 0.42)
        box('L_library', '#d08a5c', xx - 0.03, xx + 0.45, 0.42, 0.48, zz - 0.03, zz + 0.45)
        for k, (dx, h, tone) in enumerate(((-0.12, 1.1, '#2f6b4a'), (0.06, 1.42, '#3f8a5c'), (0.24, 1.2, '#2f6b4a'), (0.38, 0.95, '#57a870'))):
            box('L_library', tone, xx + dx, xx + dx + 0.16, 0.48, h, zz + 0.12 + 0.05 * (k % 2), zz + 0.2 + 0.05 * (k % 2))
    shade('L_library', -0.75, 0.0, -7.6, -6.4, 0.4)
    for z, h, tone in ((-7.0, 0.0, '#c09a68'), (-7.55, 0.0, '#b48d5c'), (-7.25, 0.34, '#caa573')):
        box('L_library', tone, -0.62, -0.08, h, h + 0.33, z, z + 0.48)
        box('L_library', '#8f6d42', -0.38, -0.32, h, h + 0.33, z + 0.48, z + 0.485)
        box('L_library', '#f0ebe0', -0.56, -0.42, h + 0.12, h + 0.22, z + 0.48, z + 0.485)
    # A dotted guide path up the corridor, then right to the lab door.
    middle = -13.8
    for k in range(38):
        zz = -0.2 - k * 0.36
        quad('L_library', 'pic:dots', [(-2.78, 0.004, zz), (-2.42, 0.004, zz), (-2.42, 0.004, zz - 0.36), (-2.78, 0.004, zz - 0.36)])
    for k in range(4):
        xx = -2.42 + k * 0.36
        quad('L_library', 'pic:dots', [(xx, 0.004, middle + 0.18), (xx + 0.36, 0.004, middle + 0.18), (xx + 0.36, 0.004, middle - 0.18), (xx, 0.004, middle - 0.18)])

    # 2. The stairs up from the floor below, a slogan on every riser.
    p = 'L_stairs'
    for i in range(DOWN):
        z, h = DEEP + i * STEP, -RISE * (i + 1)
        dim = 1 - 0.075 * i
        tone = lambda code: '#' + ''.join(f'{int(int(code[k:k + 2], 16) * dim):02x}' for k in (1, 3, 5))
        quad(p, 'flat:' + tone('#6d675d'), [(up0, h, z), (up1, h, z), (up1, h + RISE, z), (up0, h + RISE, z)])
        if i < DOWN - 1:
            quad(p, 'flat:' + tone('#b8b1a2'), [(up0, h, z + STEP), (up1, h, z + STEP), (up1, h, z), (up0, h, z)])
            quad(p, 'flat:' + tone('#8d8677'), [(up0, h + 0.002, z + STEP), (up1, h + 0.002, z + STEP), (up1, h + 0.002, z + STEP - 0.05), (up0, h + 0.002, z + STEP - 0.05)])
        if i < 6:
            picture(p, f'strip_{i}', 18.2, h + 0.01, z + 0.012)
    for z, h in ((4.78, 0.004), (landing + 0.15, -RISE * DOWN + 0.004)):
        for i in range(13):
            x = up0 + 0.25 + i * 0.3
            quad(p, 'pic:dots', [(x, h, z + 0.3), (x + 0.3, h, z + 0.3), (x + 0.3, h, z), (x, h, z)])
    for x in (up0 + 0.05, up1 - 0.13):
        top, low = 0.92, 0.92 - RISE * (DOWN - 1)
        quad(p, 'flat:#dfe6ee', [(x, low, landing + 0.1), (x + 0.09, low, landing + 0.1), (x + 0.09, top, DEEP + 0.1), (x, top, DEEP + 0.1)])
        for i in range(DOWN):
            z = DEEP + 0.1 + i * STEP
            box(p, '#8e97a6', x + 0.02, x + 0.06, -RISE * (i + 1), top - RISE * i - 0.02, z, z + 0.04)
        for z, h in ((DEEP + 0.02, 0.0), (landing + 0.12, -RISE * DOWN)):
            box(p, '#c4cad6', x - 0.02, x + 0.11, h, h + 1.0, z, z + 0.1)

    # 3. Low things along the library side, seen from behind.
    p = 'L_library'
    for x in (lib0 - 0.12, lib1):
        box(p, '#a87f5c', x, x + 0.12, 0, 0.5, DEEP - 0.04, 5.56)
    box(p, '#5c5148', lib0 + 0.3, lib1 - 0.3, 0, 0.02, 4.5, 5.1)
    for k in range(5):
        box(p, '#6f6359', lib0 + 0.36, lib1 - 0.36, 0.02, 0.025, 4.56 + k * 0.1, 4.6 + k * 0.1)
    shade(p, 10.95, 12.0, 4.85, 5.2, 0.45)
    for x in (11.05, 11.85):
        box(p, '#3a2c20', x, x + 0.06, 0, 1.12, 5.02, 5.08)
    box(p, '#8a6648', 10.98, 11.98, 0.52, 1.14, 5.06, 5.1)
    picture(p, 'sign_library', 11.0, 0.58, 5.105, size=(0.96, 0.5))
    shade(p, 12.6, 14.7, 4.3, 5.2, 0.45)
    for x in (12.7, 14.43):
        box(p, '#3c4a52', x, x + 0.07, 0, 0.7, 4.5, 4.57)
    box(p, '#6f9c98', 12.75, 14.45, 0.3, 0.69, 5.0, 5.04)
    box(p, '#a9d6d0', 12.65, 14.55, 0.69, 0.74, 4.42, 5.1)
    box(p, '#7a4a30', 12.65, 14.55, 0.69, 0.74, 5.1, 5.11)
    picture(p, 'sign_return', 12.89, 0.76, 4.75)
    shade(p, -0.4, 3.5, 4.4, 5.2, 0.5)
    for i in range(4):
        x = -0.35 + i * 0.94
        box(p, '#7a6352', x, x + 0.9, 0.4, 0.5, 4.55, 5.1)
        box(p, '#4c3b30', x, x + 0.9, 0.36, 0.48, 5.1, 5.11)
        for xx in (x + 0.1, x + 0.75):
            box(p, '#9aa2b0', xx, xx + 0.05, 0, 0.36, 5.03, 5.08)
    # A school desk left in the corridor, its basket underneath.
    shade(p, 15.5, 16.4, 4.3, 5.1, 0.45)
    for x in (15.55, 16.27):
        for z in (4.4, 4.95):
            box(p, '#c4cad6', x, x + 0.05, 0, 0.68, z, z + 0.05)
    box(p, '#2e3550', 15.6, 16.27, 0.42, 0.62, 4.45, 4.98)
    box(p, '#7d93ab', 15.48, 16.4, 0.68, 0.73, 4.35, 5.02)
    box(p, '#4b5a72', 15.48, 16.4, 0.68, 0.73, 5.02, 5.03)
    quad(p, 'flat:#e9ebf0', [(15.7, 0.735, 4.85), (15.95, 0.735, 4.88), (15.98, 0.735, 4.55), (15.73, 0.735, 4.52)])
    # Inside the library: carpet, shelves of books, reading tables.
    p = 'L_rooms'
    quad(p, 'flat:#4b4f63', [(-1.6, 0.0, 15), (15.4, 0.0, 15), (15.4, 0.0, 5.5), (-1.6, 0.0, 5.5)])
    for x in (-0.9, 1.9, 4.7, 11.9):
        for z in (7.5, 9.6, 11.7):
            if x > 11 and z > 9:
                continue
            shade(p, x - 0.1, x + 2.35, z, z + 0.25, 0.4)
            box(p, '#8a6a4c', x, x + 2.2, 0, 1.5, z - 0.42, z)
            box(p, '#a98560', x - 0.03, x + 2.23, 1.5, 1.55, z - 0.45, z + 0.03)
            for h in (0.12, 0.6, 1.08):
                box(p, '#241c22', x + 0.06, x + 2.14, h, h + 0.4, z, z + 0.004)
                picture(p, 'books', x + 0.08, h, z + 0.008, tile=True, size=(2.04, 0.36))
    for x, z in ((8.3, 7.4), (8.3, 9.7), (12.2, 9.9)):
        shade(p, x - 0.1, x + 2.5, z - 0.1, z + 1.2, 0.35)
        box(p, '#b58f66', x, x + 2.3, 0.6, 0.66, z, z + 1.0)
        box(p, '#8a6a4c', x, x + 2.3, 0.52, 0.6, z + 0.98, z + 1.0)
        for a in (0.05, 2.17):
            box(p, '#5a4534', x + a, x + a + 0.08, 0, 0.55, z + 0.9, z + 0.98)
        for a in (0.25, 1.35):
            for zz in (z - 0.35, z + 1.12):
                box(p, '#5f7f74', x + a, x + a + 0.55, 0.38, 0.44, zz, zz + 0.4)
                box(p, '#46615a', x + a, x + a + 0.55, 0.3, 0.38, zz + 0.38, zz + 0.4)
        box(p, '#e6e2d4', x + 0.5, x + 0.85, 0.66, 0.68, z + 0.3, z + 0.55)
        box(p, '#b0574f', x + 1.5, x + 1.75, 0.66, 0.72, z + 0.45, z + 0.8)
    # Left of the lab's corridor. Counselling: a sofa and two chairs round a low table, in the dark.
    def carpet(tone, z0, z1):
        quad(p, 'flat:' + tone, [(-10.2, 0.0, z1), (-DEEP - 0.25, 0.0, z1), (-DEEP - 0.25, 0.0, z0), (-10.2, 0.0, z0)])
    carpet('#6c6a78', -5.3, -0.32)
    shade(p, -9.6, -7.1, -5.0, -4.1, 0.4)
    box(p, '#4d7f78', -9.5, -7.3, 0.0, 0.42, -4.9, -4.2)
    box(p, '#5f978f', -9.5, -7.3, 0.42, 0.85, -4.9, -4.68)
    box(p, '#c79a6a', -9.0, -7.8, 0.36, 0.42, -3.7, -3.0)
    box(p, '#e9e3d2', -8.6, -8.25, 0.42, 0.44, -3.5, -3.25)
    for x in (-9.4, -7.9):
        box(p, '#b56a5c', x, x + 0.75, 0.0, 0.4, -2.7, -2.1)
        box(p, '#cf8474', x, x + 0.75, 0.4, 0.75, -2.22, -2.1)
    # The career room: the one with the light on and streamers up.
    carpet('#b89a86', -10.2, -5.5)
    for x in (-9.6, -7.9):
        shade(p, x - 0.05, x + 1.4, -8.8, -7.7, 0.35)
        box(p, '#f0e6d6', x, x + 1.3, 0.64, 0.7, -8.7, -8.0)
        box(p, '#c0a488', x, x + 1.3, 0.56, 0.64, -8.02, -8.0)
        for a in (0.05, 1.19):
            box(p, '#8d7a6a', x + a, x + a + 0.06, 0.0, 0.56, -8.08, -8.02)
        for a, tone in ((0.12, '#e2705c'), (0.75, '#f0b34a')):
            box(p, tone, x + a, x + a + 0.42, 0.36, 0.42, -7.9, -7.52)
            box(p, tone, x + a, x + a + 0.42, 0.42, 0.78, -7.56, -7.52)
        box(p, '#6f8fd0', x + 0.2, x + 0.5, 0.7, 0.74, -8.5, -8.25)
        box(p, '#ffffff', x + 0.75, x + 1.05, 0.7, 0.72, -8.45, -8.2)
    # The class room behind the long frosted glass.
    carpet('#74767c', END + 0.3, -10.5)
    for x in (-7.2, -8.9):
        for z in (-14.0, -15.3, -16.6):
            shade(p, x - 0.05, x + 1.05, z + 0.1, z + 0.95, 0.35)
            box(p, '#5478ad', x + 0.2, x + 0.75, 0.4, 0.45, z + 0.5, z + 0.9)
            box(p, '#3f5f8c', x + 0.2, x + 0.75, 0.45, 0.8, z + 0.88, z + 0.92)
            box(p, '#7d8596', x + 0.05, x + 0.1, 0.0, 0.66, z + 0.55, z + 0.6)
            box(p, '#7d8596', x + 0.85, x + 0.9, 0.0, 0.66, z + 0.55, z + 0.6)
            box(p, '#c9a272', x, x + 0.95, 0.66, 0.71, z, z + 0.6)
            box(p, '#96744c', x, x + 0.95, 0.6, 0.66, z + 0.58, z + 0.6)
    # The posts of the long glass, and what light comes through it onto the corridor floor.
    z = CAREER[0] - 0.55
    while z - 1.05 > LAST[1]:
        box(p, '#7d4c32', -DEEP - 0.27, -DEEP + 0.02, 0, 0.72, z - 0.07, z)
        quad(p, 'frost:0.10', [(-DEEP, 0.005, z - 0.12), (-DEEP + 1.5, 0.005, z + 0.25), (-DEEP + 1.5, 0.005, z - 0.67), (-DEEP, 0.005, z - 1.0)])
        z -= 1.05
    # The print room: two copiers and shelves of paper, in the dark.
    quad(p, 'flat:#4d5364', [(0.3, 0.0, -3.9), (6.2, 0.0, -3.9), (6.2, 0.0, LAB_NEAR + 0.4), (0.3, 0.0, LAB_NEAR + 0.4)])
    for x in (1.6, 3.6):
        shade(p, x - 0.1, x + 1.3, -8.6, -7.5, 0.4)
        box(p, '#c9ced8', x, x + 1.2, 0, 0.95, -8.5, -7.7)
        box(p, '#8f96a6', x + 0.06, x + 1.14, 0.12, 0.5, -7.7, -7.68)
        box(p, '#3a4056', x - 0.02, x + 1.22, 0.95, 1.08, -8.5, -7.75)
        box(p, 'glow:#49f6a0', x + 0.95, x + 1.05, 1.0, 1.03, -7.75, -7.74)
        box(p, '#f0ebe0', x + 0.3, x + 0.75, 1.08, 1.12, -8.3, -7.95)
    for x, h, tone in ((4.9, 0.0, '#c09a68'), (5.45, 0.0, '#b48d5c'), (5.15, 0.36, '#caa573')):
        box(p, tone, x, x + 0.5, h, h + 0.35, -5.4, -4.9)
    # The lab, measure for measure the room of the fight (classroom.gd): the desks along the wall
    # with the gap at the door, the open floor, the windows and the code screen at the back.
    back = END + 0.3
    quad('L_labfloor', 'floor:lab', [(0.3, 0.0, LAB_NEAR), (17.0, 0.0, LAB_NEAR), (17.0, 0.0, back), (0.3, 0.0, back)])
    for col, cx in enumerate((4.6, 1.65)):
        for row in range(4):
            if col == 1 and row in (1, 2):
                continue
            z = back + 1.24 + 1.95 * row
            shade(p, cx - 1.2, cx + 1.25, z - 0.3, min(z + 0.95, LAB_NEAR), 0.4)
            box(p, '#767d92', cx - 1.15, cx + 1.15, 0.71, 0.77, z - 0.39, z + 0.39)
            box(p, '#39405a', cx - 1.15, cx + 1.15, 0.11, 0.71, z + 0.355, z + 0.385)
            for a in (-0.57, 0.57):
                x = cx + a
                box(p, '#10121b', x - 0.05, x + 0.05, 0.77, 0.93, z - 0.25, z - 0.19)
                box(p, '#10121b', x - 0.34, x + 0.34, 0.89, 1.37, z - 0.225, z - 0.175)
                fill(p, f'code_{(row + col + (a > 0)) % 3}', x - 0.3, x + 0.3, 0.94, 1.34, z - 0.17, lit=True)
                box(p, '#2a2f3c', x - 0.24, x + 0.24, 0.77, 0.79, z + 0.05, z + 0.21)
                if row < 3:
                    box(p, '#1c1f2a', x - 0.04, x + 0.04, 0, 0.44, z + 0.66, z + 0.74)
                    box(p, '#26357a', x - 0.25, x + 0.25, 0.44, 0.51, z + 0.46, z + 0.94)
                    box(p, '#26357a', x - 0.24, x + 0.24, 0.54, 1.06, z + 0.885, z + 0.955)
    # The lamp somebody left on.
    x, z = 5.55, back + 3.19
    box(p, '#2b2b33', x - 0.025, x + 0.025, 0.77, 1.13, z - 0.12, z - 0.08)
    box(p, '#c9a05a', x - 0.12, x + 0.12, 1.07, 1.17, z - 0.14, z + 0.06)
    box(p, 'glow:#ffc87a', x - 0.09, x + 0.09, 1.05, 1.07, z - 0.11, z + 0.07)
    # The moon through the windows: two clear panes, then the shadow of the blinds.
    for x in (1.55, 5.1, 8.65):
        for a in (0.05, 1.47):
            z = back + 1.75
            quad(p, 'moon:0.42', [(x + a + 0.2, 0.006, z + 0.75), (x + a + 1.5, 0.006, z + 0.75), (x + a + 1.33, 0.006, z), (x + a, 0.006, z)])
            for k in range(6):
                h = z + 0.8 + k * 0.14
                quad(p, 'moon:0.24', [(x + a + 0.24 + k * 0.03, 0.006, h + 0.07), (x + a + 1.54 + k * 0.03, 0.006, h + 0.07), (x + a + 1.52 + k * 0.03, 0.006, h), (x + a + 0.22 + k * 0.03, 0.006, h)])
    p = 'L_library'
    # Moonlight from the windows over the bench.
    for x in (-0.6, 1.5, 7.0):
        quad(p, 'moon:0.13', [(x, 0.005, 4.4), (x + 1.7, 0.005, 4.4), (x + 1.35, 0.005, 2.5), (x - 0.35, 0.005, 2.5)])

    # 4. The teal wall facing the stairs.
    p = 'N_lobby'
    stand(shift=7.8)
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
    wall(p, 12.5, 16.6, mint)
    picture(p, 'poster_note', 12.85, 1.35, 0.02)
    box(p, '#58b83a', 13.75, 16.15, 0.95, 2.3, 0, 0.03)
    for x, name in ((13.95, 'poster_stars'), (14.75, 'poster_book'), (15.5, 'poster_club')):
        picture(p, name, x, 1.13, 0.04)
    fittings(p, 10.95, 12.35, 2.2, z, -1, vent=True)
    box(p, '#eef0f2', 11.3, 12.0, 2.42, 2.62, 0, 0.03)
    box(p, '#5a6a86', 11.38, 11.92, 2.49, 2.55, 0.03, 0.034)
    switch(p, 12.7)
    switch(p, 13.45, 1.25)
    outlet(p, 7.0)
    outlet(p, 16.3)
    box(p, '#249a85', 6.8, 12.5, 2.72, 2.78, 0, 0.02)
    box(p, '#8cc9bf', 12.5, 16.6, 2.72, 2.78, 0, 0.02)
    for x in (13.72, 16.12):
        box(p, '#3f8f28', x, x + 0.06, 0.92, 2.33, 0, 0.045)
    for h in (0.92, 2.27):
        box(p, '#3f8f28', 13.72, 16.18, h, h + 0.06, 0, 0.045)
    camera(p, 10.45)
    pillar(p, '#57a5dd', '#3b7db0', 16.6, 17.4)
    box(p, '#2c3040', 16.7, 17.3, 2.2, 2.66, 0.45, 0.55)
    picture(p, 'exit', 16.73, 2.22, 0.56, lit=True)
    wall(p, 17.4, 17.7, cream, olive)

    # 5. Walking west: the fire door and the counselling-side door, from right to left.
    p = 'N_doors'
    stand(mirror=29.9)
    wall(p, 15.3, 19.9, cream, olive, holes=[(15.7, 17.4, 0, 2.4), (18.6, 19.6, 0, 2.1)])
    z = sunk(p, 15.7, 17.4, 2.4, '#d8cc9f', '#c6ba8c', deep=0.12)
    box(p, '#6b6450', 17.14, 17.3, 0.88, 1.14, z, z + 0.02)
    box(p, '#d8dce4', 17.18, 17.26, 0.95, 1.05, z, z + 0.07)
    picture(p, 'poster_note', 16.0, 1.25, z + 0.02)
    picture(p, 'poster_club', 16.65, 1.2, z + 0.02)
    box(p, '#a59a6f', 15.78, 17.32, 0.08, 0.1, z, z + 0.01)
    box(p, '#c9bd90', 15.86, 17.24, 0.24, 1.05, z, z + 0.008)
    box(p, '#6c727e', 15.8, 16.2, 2.12, 2.24, z, z + 0.1)
    box(p, '#8f96a2', 16.05, 16.5, 2.24, 2.27, z + 0.04, z + 0.12)
    for x, h, name in ((17.75, 1.62, 'sheet_a'), (18.02, 1.5, 'sheet_b'), (17.78, 1.25, 'sheet_a')):
        picture(p, name, x, h, 0.02)
    switch(p, 18.3, 1.05)
    outlet(p, 17.8)
    z = sunk(p, 18.6, 19.6, 2.1, '#8f9098', '#b9bcc4')
    fittings(p, 18.6, 19.6, 2.1, z, 1)
    box(p, '#161a28', 18.95, 19.3, 1.2, 1.65, z, z + 0.012)
    box(p, '#b98a20', 18.57, 19.63, 2.27, 2.78, 0, 0.025)
    box(p, '#e3b23c', 18.6, 19.6, 2.3, 2.75, 0, 0.03)
    for k in range(4):
        box(p, '#7a5510', 18.76 + k * 0.18, 18.88 + k * 0.18, 2.46, 2.6, 0.03, 0.034)
    pillar(p, cream, '#c9bf98', 19.9, 20.5, out=0.35)

    # 6. The long frosted glass, up to the corner.
    p = 'N_glass'
    stand()
    low = '#d6d2cc'
    bays = (0.55, 3.2, 5.85)
    wall(p, 0.4, 9.4, low, holes=[(x, x + 2.45, 1.1, 2.85) for x in bays])
    for n, x0 in enumerate(bays):
        for i in range(3):
            picture(p, 'glass_' + 'dafebdcfe'[n * 3 + i], x0 + i * 0.817, 1.1, -0.12, lit=True, tile=True, size=(0.817, 1.74))
        pane(p, x0, x0 + 2.45, 1.1, 2.85, steel, deep=0.12, bars=2)
        # A band of reflected tube light across the glass, and the ledge under it.
        for a in (0.35, 1.55):
            quad(p, 'gloss:0.10', [(x0 + a, 1.1, -0.1), (x0 + a + 0.28, 1.1, -0.1), (x0 + a + 0.78, 2.85, -0.1), (x0 + a + 0.5, 2.85, -0.1)])
        box(p, '#c4cad6', x0 - 0.1, x0 + 2.55, 1.0, 1.05, 0, 0.12)
        for k in range(1, 3):
            box(p, '#c2bdb6', x0 + k * 0.817 - 0.01, x0 + k * 0.817 + 0.01, 0.17, 1.0, 0, 0.012)
    outlet(p, 3.0)
    outlet(p, 8.9)
    switch(p, 8.75, 1.3)
    picture(p, 'sheet_b', 9.05, 1.4, 0.02)
    # Newspaper racks.
    shade(p, 6.55, 8.75, 0.3, 1.0, 0.45)
    for x in (6.6, 7.7):
        for xx in (x + 0.05, x + 0.9):
            box(p, '#4a4f5c', xx, xx + 0.06, 0, 0.8, 0.5, 0.56)
        quad(p, 'flat:#5b3c2c', [(x, 0.78, 0.92), (x + 1.0, 0.78, 0.92), (x + 1.0, 1.02, 0.3), (x, 1.02, 0.3)])
        box(p, '#3f2a20', x, x + 1.0, 0.7, 0.78, 0.9, 0.93)
        for a, b, tone in ((0.06, 0.48, '#e9ebf0'), (0.52, 0.94, '#d6dbe8')):
            quad(p, 'flat:' + tone, [(x + a, 0.8, 0.88), (x + b, 0.8, 0.88), (x + b, 1.0, 0.36), (x + a, 1.0, 0.36)])
            for k in range(4):
                h, zz = 0.83 + k * 0.045, 0.8 - k * 0.116
                quad(p, 'flat:#7d86a0', [(x + a + 0.05, h + 0.004, zz), (x + b - 0.05, h + 0.004, zz), (x + b - 0.05, h + 0.016, zz - 0.03), (x + a + 0.05, h + 0.016, zz - 0.03)])
    # The tube that came down: it hangs by one end, and its cable still carries current.
    quad(p, 'flat:#5a6278', [(4.05, 2.98, 0.33), (5.2, 2.2, 0.33), (5.3, 2.34, 0.33), (4.15, 3.12, 0.33)])
    quad(p, 'flat:#aab2c4', [(4.12, 2.92, 0.36), (5.12, 2.24, 0.36), (5.16, 2.3, 0.36), (4.16, 2.98, 0.36)])
    box(p, 'glow:#ff6a7c', 5.18, 5.25, 2.18, 2.25, 0.36, 0.37)
    box(p, '#15131a', 5.36, 5.4, 1.5, LIP, 0.3, 0.34)
    box(p, '#15131a', 5.24, 5.4, 1.46, 1.5, 0.3, 0.34)
    box(p, '#15131a', 5.24, 5.28, 0.02, 1.5, 0.3, 0.34)
    pillar(p, steel, '#7b8496', 0.0, 0.4)
    # At the turn, a lit sign on an arm out over the passage: this way to the lab.
    box(p, '#39425a', -1.95, 0.05, 2.62, 2.68, 0.16, 0.22)
    box(p, '#10152c', -1.95, -0.15, 1.92, 2.62, 0.14, 0.2)
    picture(p, 'sign_way', -1.9, 1.97, 0.21, lit=True, size=(1.7, 0.6))

    # 7. Past the turn: a wooden glass room and brick, in the dark.
    p = 'N_west'
    pillar(p, '#7a4b30', '#5c3622', -5.6, -DEEP, out=0.2)
    wall(p, -9.4, -5.6, '#6a4029', holes=[(-9.3, -5.7, 0.25, 2.9)])
    box(p, '#24322f', -9.3, -5.7, 0.25, 2.9, -0.16, -0.12)
    frame(p, '#7a4b30', -9.35, -5.65, 0.2, 2.95, -0.12, thick=0.1, deep=0.12, bars=3)
    box(p, '#4a5a4e', -9.3, -5.7, 0.25, 1.2, -0.12, -0.11)
    wall(p, -15.0, -9.4, '#7d5a48')
    picture(p, 'brick', -15.0, 0.165, 0.012, tile=True, size=(5.6, 2.98))
    box(p, '#5a5f6c', -12.0, -10.4, 1.25, 2.55, 0, 0.04)
    box(p, '#26343a', -11.9, -11.25, 1.35, 2.45, 0.04, 0.05)
    box(p, '#26343a', -11.15, -10.5, 1.35, 2.45, 0.04, 0.05)
    box(p, '#8f1f28', -10.1, -9.75, 0.95, 1.4, 0, 0.18)
    box(p, '#c22a30', -10.13, -9.72, 1.4, 1.46, 0, 0.21)
    # The cleaning cart.
    shade(p, -8.3, -7.1, 0.3, 1.1, 0.45)
    box(p, '#2f4f94', -8.2, -7.7, 0.08, 0.62, 0.4, 0.9)
    box(p, '#8fb4d6', -7.62, -7.15, 0.08, 0.95, 0.35, 0.8)
    for k in range(3):
        box(p, '#6f94b6', -7.58, -7.19, 0.16 + k * 0.26, 0.18 + k * 0.26, 0.8, 0.81)
    for x, tone in ((-8.1, '#4a7fd0'), (-7.95, '#d8dce4'), (-7.82, '#c22a30')):
        box(p, tone, x, x + 0.04, 0.5, 1.75, 0.55, 0.59)

    # 8. The right-hand wall of the lab's corridor: the student council, the print room.
    p = 'N_rooms'
    stand()
    gate(p, steel, -2.05, -0.95, 2.3)
    blade(p, 'sign_council', 2.04, 0.57, 2.3, -2.2, '#30402c')
    gate(p, steel, -6.2, -5.2, 2.3)
    box(p, '#5f877d', 0.05, 0.12, 0, 2.3, -6.2, -5.2)
    blade(p, 'sign_print', 1.26, 0.51, 2.3, -6.35, '#5a5470')

    # 8b. The entrances on the left, brown portals one after the other: counselling, the career
    # room with its door open and the light on, and the last door before the music room.
    wood, dark_wood = '#a4643f', '#6e4029'
    for z0, z1 in (COUNSEL, CAREER, LAST):
        gate(p, wood, z0, z1, 2.3, x0=-DEEP - 0.3, x1=-DEEP + 0.34, thick=0.34)
        box(p, dark_wood, -DEEP + 0.29, -DEEP + 0.345, 0, 2.3, z1 - 0.01, z1 + 0.35)
        box(p, dark_wood, -DEEP - 0.3, -DEEP + 0.34, 1.1, 1.13, z1 + 0.34, z1 + 0.345)
        box(p, '#15131a', -DEEP - 0.31, -DEEP + 0.35, 0, 0.13, z1, z1 + 0.35)
        box(p, '#4a342a', -DEEP + 0.4, -DEEP + 1.1, 0, 0.02, z0 + 0.1, z1 - 0.1)
        box(p, '#6b4d3d', -DEEP + 0.46, -DEEP + 1.04, 0.02, 0.024, z0 + 0.18, z1 - 0.18)

    def ajar(z0, tone, trim, glass, lit=False):
        """A door standing open into the room, seen from the front."""
        x0, x1, z = -DEEP - 1.4, -DEEP - 0.36, z0 + 0.02
        shade(p, x0, x1, z, z + 0.3, 0.4)
        box(p, tone, x0, x1, 0.02, 2.14, z, z + 0.06)
        frame(p, trim, x0, x1, 0.02, 2.14, z + 0.06, thick=0.07, deep=0.015)
        box(p, glass, x0 + 0.22, x1 - 0.22, 0.95 if lit else 0.35, 1.85, z + 0.06, z + 0.07)
        frame(p, trim, x0 + 0.18, x1 - 0.18, 0.91 if lit else 0.31, 1.89, z + 0.06, thick=0.05, deep=0.025)
        box(p, '#e6eaf2', x0 + 0.09, x0 + 0.15, 0.84, 1.1, z + 0.06, z + 0.12)
    ajar(COUNSEL[0], wood, dark_wood, '#2f4f4a')
    ajar(CAREER[0], '#d09a78', '#a06c50', '#ffe6e0', lit=True)
    ajar(LAST[0], '#39414c', '#222831', '#3f6670')
    for name, w, t, z0 in (('sign_counsel', 1.5, 0.63, COUNSEL[0]), ('sign_career', 1.86, 0.63, CAREER[0])):
        blade(p, name, w, t, 2.3, z0 - 0.36, '#3b2218' if name == 'sign_counsel' else '#4a3f6c', root=-DEEP + 0.34 + w + 0.16)
    # What spills out of the career room.
    quad('L_library', 'spill:0.30', [(-DEEP, 0.005, CAREER[1]), (-DEEP + 1.9, 0.005, CAREER[1] + 0.5), (-DEEP + 1.9, 0.005, CAREER[0] - 0.1), (-DEEP, 0.005, CAREER[0])])
    # The back walls of the lit rooms.
    stand(back=-10.2)
    wall(p, -10.2, -DEEP - 0.25, '#c99a92', '#a86a5c', split=0.9)
    for k in range(16):
        x = -9.9 + k * 0.27
        box(p, ('#ff9fb8', '#ffd35a', '#ffffff', '#ff7a8c')[k % 4], x, x + 0.06, 1.35 + 0.18 * (k * 7 % 3), 2.9, 0.02, 0.035)
    lip(p, -10.2, -DEEP - 0.25)
    stand(back=END + 0.3)
    wall(p, -10.2, -DEEP - 0.25, '#b7c2bd', '#8a9a94', split=0.9)
    box(p, '#8a6a4c', -9.6, -6.1, 1.0, 2.5, 0, 0.05)
    box(p, '#2d5a4a', -9.5, -6.2, 1.1, 2.4, 0.05, 0.055)
    box(p, '#dfeae2', -9.2, -7.9, 2.0, 2.04, 0.055, 0.058)
    box(p, '#dfeae2', -9.2, -8.3, 1.75, 1.79, 0.055, 0.058)
    lip(p, -10.2, -DEEP - 0.25)
    stand()

    # 9. The lab, as in the real corridor: a blue portal standing out of the wall, fairy lights,
    # two wooden leaves. The far one (N_DoorL) swings in, the near one stays shut.
    p = 'N_lab'
    blue, deep_blue = '#8296dc', '#5267ad'
    z0, z1 = LAB
    gate(p, blue, z0, z1, 2.4, x0=-0.34, x1=0.3, thick=0.34)
    box(p, deep_blue, -0.36, -0.3, 0, 2.4, z1 - 0.01, z1 + 0.36)
    box(p, '#15131a', -0.36, 0.3, 0, 0.13, z1, z1 + 0.37)
    for i in range(14):
        zz = z0 + 0.1 + i * 0.17
        sag = 0.14 * (1 - ((i % 4) - 2) ** 2 / 4)
        box(p, ('glow:#ffd98a', 'glow:#ff8f8f', 'glow:#8fe8ff')[i % 3], -0.38, -0.33, 2.36 - sag, 2.41 - sag, zz, zz + 0.05)
    box(p, '#4a3a2a', -0.16, 0.0, 1.65, 1.78, z0 - 1.2, z0 - 1.05)
    box(p, 'glow:#ffb868', -0.15, -0.01, 1.78, 2.0, z0 - 1.19, z0 - 1.06)
    blade(p, 'sign_lab', 2.7, 0.77, 2.3, z0 - 0.36, '#4a5ea3', root=-0.34)
    box(p, '#39466e', -1.15, -0.4, 0, 0.02, z0 + 0.05, z1 - 0.05)
    box(p, '#7f95da', -1.08, -0.47, 0.02, 0.024, z0 + 0.13, z1 - 0.13)
    box(p, '#39466e', -1.04, -0.51, 0.024, 0.028, z0 + 0.18, z1 - 0.18)

    def leaf(part, a, b, knob):
        box(part, '#e0cda0', 0.06, 0.13, 0, 2.2, a, b)
        for x in (0.05, 0.14):
            quad(part, 'lit:lab_window', [(x, 0.95, b - 0.25), (x, 0.95, a + 0.25), (x, 1.77, a + 0.25), (x, 1.77, b - 0.25)] if x > 0.1 else
                 [(x, 0.95, a + 0.25), (x, 0.95, b - 0.25), (x, 1.77, b - 0.25), (x, 1.77, a + 0.25)])
        for x0, x1 in ((0.03, 0.06), (0.13, 0.16)):
            box(part, '#a08c62', x0, x1, 0.88, 0.95, a + 0.2, b - 0.2)
            box(part, '#a08c62', x0, x1, 1.77, 1.84, a + 0.2, b - 0.2)
            box(part, '#a08c62', x0, x1, 0.95, 1.77, a + 0.2, a + 0.26)
            box(part, '#a08c62', x0, x1, 0.95, 1.77, b - 0.26, b - 0.2)
            box(part, '#f0f4fa', x0 - 0.02, x1 + 0.02, 0.76, 0.86, knob, knob + 0.09)
    half = (z0 + z1) / 2
    leaf('N_DoorL', z0, half, half - 0.16)
    leaf('N_DoorR', half, z1, half + 0.07)

    # The lab's back wall as in the fight: windows on the night, then the code screen.
    p = 'N_inside'
    stand(back=back)
    windows = [(x, x + 2.85) for x in (1.55, 5.1, 8.65)]
    wall(p, 0.3, 17.0, '#2b3550', '#1d2438', split=0.7, holes=[(a, b, 0.95, 2.6) for a, b in windows])
    box(p, '#44527a', 0.3, 17.0, 0.69, 0.74, 0, 0.07)
    for a, b in windows:
        for k in range(2):
            x = a + k * 1.425
            fill(p, 'night', x, x + 1.425, 0.95, 2.6, -0.1, lit=True)
        frame(p, '#8e9ab4', a, b, 0.95, 2.6, -0.08, thick=0.07, deep=0.12, bars=1)
    box(p, '#10121b', 12.3, 15.8, 0.81, 2.43, 0, 0.07)
    fill(p, 'code_big', 12.4, 15.7, 0.9, 2.34, 0.08, lit=True)
    lip(p, 0.3, 17.0)

    # The far end, facing the viewer: the music room, and a bare cream wall beside it.
    p = 'N_end'
    stand(back=END)
    brown = '#6a4032'
    wall(p, -DEEP, -1.7, brown, holes=[(-4.05, -2.95, 0, 2.1)])
    z = sunk(p, -4.05, -2.95, 2.1, '#8c3b2e', '#4a2a20')
    frame(p, '#e6d5bb', -3.9, -3.1, 0.2, 1.85, z, thick=0.03, deep=0.01)
    picture(p, 'sheet_a', -3.62, 1.2, z + 0.02)
    box(p, '#d8b04a', -3.08, -3.02, 0.9, 1.1, z, z + 0.05)
    picture(p, 'sign_music', -3.5 - 0.66, 2.36, 0.04)
    for x, h, tone in ((-2.42, 1.5, '#ff8a3a'), (-2.46, 1.34, '#e2602a'), (-2.4, 1.18, '#ffb04a')):
        box(p, tone, x, x + 0.14, h, h + 0.12, 0, 0.04)
    wall(p, -1.7, 0.0, '#d8c8a4')
    lip(p, -DEEP, 0.0)
    tube(p, -2.6, True, True)
    p = 'N_ceiling'
    stand()
    lip(p, 0, 25.5)
    lip(p, -15.0, -DEEP)
    for x, lit, mirrored in ((21.6, True, True), (17.9, False, False), (13.0, True, True), (9.7, False, False), (7.4, True, False), (1.9, True, True), (-7.5, False, False)):
        tube(p, x, lit, mirrored)
    box(p, '#1b2133', 25.5, 27.0, 0, WALL, -0.3, DEEP)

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
