"""Layers of the story pictures (prologue and dawn), 480x270 pixels, drawn 4x in the game.
Original drawing by code; no reference image. Run: python tools/make_story_art.py
Every figure has a body and a white rim layer, so the game can light one drawing at
sunset, at night and at dawn (scripts/gameplay/memory.gd).
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets/sprites/story'
W, H = 480, 270
rng = np.random.default_rng(31)


def layer(w=W, h=H):
    im = Image.new('RGBA', (w, h))
    return im, ImageDraw.Draw(im)


def save(im, name):
    OUT.mkdir(parents=True, exist_ok=True)
    im.save(OUT / f'{name}.png')


def rim(im, name, dx, reach=1):
    """White where the figure's edge faces the window light, from above and both sides."""
    a = np.array(im)[..., 3] > 0
    p = np.pad(a, 3)
    def at(x, y):
        return p[3 + y:3 + y + a.shape[0], 3 + x:3 + x + a.shape[1]]
    strong = a & ~at(0, -1)
    side = a & (~at(dx, 0) | (~at(dx * 2, -1) if reach > 1 else False))
    weak = a & ~at(-dx, 0) & ~strong & ~side
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = 255
    out[strong | side, 3] = 255
    out[weak, 3] = 110
    fall = np.linspace(1, .35, a.shape[0])[:, None]
    out[..., 3] = (out[..., 3] * fall).astype(np.uint8)
    save(Image.fromarray(out), name + '_rim')


def hair(d, cx, cy, rx, ry, base, mid, light, tufts):
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=base)
    for x, y, w, h in tufts:
        d.polygon([(cx + x - w, cy + y + h), (cx + x, cy + y), (cx + x + w, cy + y + h)], fill=base)
    # Locks hang from the crown: short strokes that steepen toward the sides, darker below.
    for i in range(64):
        u = rng.uniform(-.92, .92)
        top = -np.sqrt(1 - u * u)
        v = rng.uniform(top * .7, .75)
        x, y = cx + u * rx * .95, cy + v * ry
        n = rng.uniform(5, 12)
        d.line((x, y, x + u * n * .7, y + n), fill=mid)
    # The light catches a broken band across the upper back of the head.
    for i in range(-9, 10):
        u = i / 11
        y = cy - ry * (.50 - .30 * u * u) + rng.integers(-2, 3)
        x = cx + u * rx
        n = int(rng.integers(3, 8))
        d.line((x, y, x + u * 3, y + n), fill=light)
        if i % 2:
            d.line((x + 1, y + 1, x + 1 + u * 3, y + n - 1), fill=light)


def room():
    im, d = layer()
    wall, dark, edge = (58, 50, 78), (38, 33, 56), (84, 72, 104)
    d.rectangle((0, 0, W, H), fill=wall)
    for y in range(0, 200, 25):
        d.line((0, y, W, y), fill=(54, 46, 74))
    # Three wide windows; the holes are the sky.
    for x in (22, 176, 330):
        d.rectangle((x - 6, 12, x + 134, 170), fill=dark)
        d.rectangle((x - 4, 14, x + 132, 168), fill=edge)
        d.rectangle((x, 18, x + 128, 164), fill=(0, 0, 0, 0))
        d.rectangle((x + 62, 18, x + 66, 164), fill=edge)
        d.line((x + 62, 18, x + 62, 164), fill=dark)
        d.rectangle((x, 66, x + 128, 69), fill=edge)
        d.line((x, 70, x + 128, 70), fill=dark)
        for k in range(5):  # blinds pulled most of the way up
            d.rectangle((x, 18 + k * 6, x + 128, 20 + k * 6), fill=(116, 100, 132))
            d.line((x, 21 + k * 6, x + 128, 21 + k * 6), fill=dark)
        d.line((x + 118, 48, x + 118, 92), fill=dark)
        d.rectangle((x - 10, 169, x + 138, 174), fill=(96, 82, 114))
        d.line((x - 10, 175, x + 138, 175), fill=dark)
    # The wall below, a radiator, and the far row of desks with sleeping monitors.
    d.rectangle((0, 214, W, H), fill=(44, 38, 62))
    for x in range(0, W, 40):
        d.line((x, 214, x - 60, H), fill=(37, 32, 54))
    for x in (6, 92, 384, 440):
        d.rectangle((x, 160, x + 40, 188), fill=(26, 23, 40))
        d.rectangle((x + 3, 163, x + 37, 184), fill=(34, 32, 52))
        d.rectangle((x + 16, 188, x + 24, 194), fill=(22, 19, 34))
    d.rectangle((0, 194, W, 200), fill=(94, 66, 72))
    d.rectangle((0, 201, W, 222), fill=(40, 30, 46))
    for x in (30, 150, 300, 420):
        d.rectangle((x, 201, x + 4, 238), fill=(26, 20, 34))
    save(im, 'room')


def desk():
    """The student's own desk: a wide screen whose face is left clear for the live code."""
    im, d = layer()
    d.rectangle((158, 214, 420, 221), fill=(140, 92, 82))
    d.line((158, 214, 420, 214), fill=(214, 150, 112))
    d.rectangle((158, 222, 420, 232), fill=(70, 46, 58))
    for x in (166, 406):
        d.rectangle((x, 233, x + 7, H), fill=(40, 28, 42))
    d.rectangle((237, 117, 361, 203), fill=(20, 18, 32))
    d.rectangle((239, 119, 359, 201), fill=(52, 50, 72))
    d.rectangle((243, 123, 355, 193), fill=(8, 10, 22))
    d.rectangle((345, 196, 349, 198), fill=(96, 255, 227))
    d.rectangle((290, 204, 308, 210), fill=(30, 28, 44))
    d.rectangle((274, 210, 324, 214), fill=(42, 40, 60))
    d.rectangle((226, 217, 296, 220), fill=(40, 38, 58))
    for x in range(229, 294, 5):
        d.point((x, 218), fill=(128, 128, 156))
    d.rectangle((372, 206, 381, 214), fill=(226, 218, 206))
    d.rectangle((382, 208, 384, 211), fill=(180, 170, 170))
    save(im, 'desk')


def kid():
    """Three years ago: small, school shirt, too big a chair."""
    im, d = layer(120, 130)
    d.polygon([(18, 130), (22, 92), (34, 80), (78, 80), (90, 92), (94, 130)], fill=(196, 188, 200))
    for x, y in ((30, 96), (82, 98), (56, 104)):
        d.line((x, y, x + (56 - x) // 5, 128), fill=(158, 148, 172))
    d.polygon([(40, 80), (56, 88), (72, 80), (70, 76), (42, 76)], fill=(232, 226, 226))
    d.rectangle((48, 68, 64, 79), fill=(206, 146, 124))
    d.ellipse((20, 48, 30, 62), fill=(222, 162, 134))
    d.ellipse((82, 48, 92, 62), fill=(222, 162, 134))
    hair(d, 56, 42, 34, 34, (36, 36, 68), (54, 56, 100), (92, 98, 156),
         [(-30, -22, 9, 24), (-16, -41, 9, 20), (2, -45, 9, 22), (18, -40, 9, 20), (31, -20, 8, 24), (-26, 12, 9, 20), (26, 12, 9, 20), (-8, 18, 10, 20), (10, 18, 10, 20)])
    d.rectangle((26, 108, 86, 130), fill=(34, 32, 52))
    d.rectangle((28, 110, 84, 113), fill=(56, 54, 80))
    save(im, 'kid')
    rim(im, 'kid', 1)


def teacher():
    """From behind: round black hair, the long dark coat with red piping, one arm out."""
    im, d = layer(170, 210)
    coat, fold, red = (30, 28, 50), (46, 44, 74), (214, 40, 78)
    d.polygon([(52, 210), (56, 134), (66, 106), (84, 96), (124, 96), (142, 106), (150, 134), (158, 210)], fill=coat)
    for x0, x1 in ((78, 70), (96, 94), (114, 120), (132, 144)):
        d.line((x0, 118, x1, 210), fill=fold)
    d.line((104, 100, 104, 210), fill=(20, 18, 36))
    d.line((66, 107, 58, 134), fill=red)
    d.line((142, 107, 150, 134), fill=red)
    d.polygon([(80, 98), (104, 108), (128, 98), (124, 91), (84, 91)], fill=(52, 50, 82))
    d.line((80, 99, 104, 109), fill=red)
    d.line((104, 109, 128, 99), fill=red)
    d.rectangle((96, 84, 112, 93), fill=(196, 140, 122))
    d.ellipse((62, 54, 73, 70), fill=(224, 166, 142))
    d.ellipse((135, 54, 146, 70), fill=(224, 166, 142))
    hair(d, 104, 48, 38, 40, (18, 17, 32), (34, 32, 58), (66, 64, 104),
         [(-33, -16, 10, 24), (-18, -42, 14, 18), (4, -45, 15, 18), (22, -38, 12, 18), (33, -14, 9, 24), (-20, 20, 12, 18), (0, 23, 14, 18), (20, 20, 12, 18)])
    # Temple of the glasses, just visible past the hair on both sides.
    d.line((64, 58, 70, 57), fill=(220, 228, 240))
    d.line((138, 57, 144, 58), fill=(220, 228, 240))
    body = im.copy()
    # Arm reaching left and down to the student's shoulder.
    d.polygon([(70, 104), (60, 112), (26, 138), (22, 150), (34, 156), (68, 138), (80, 124)], fill=coat)
    d.line((60, 114, 27, 140), fill=fold)
    d.line((21, 149, 34, 156), fill=red)
    d.polygon([(22, 149), (12, 154), (8, 162), (12, 167), (24, 166), (33, 157)], fill=(236, 184, 158))
    for x in (12, 16, 20):
        d.line((x, 160, x - 1, 166), fill=(180, 118, 104))
    save(im, 'teacher_arm')
    rim(im, 'teacher_arm', -1)
    b = ImageDraw.Draw(body)
    b.polygon([(66, 108), (54, 122), (48, 172), (58, 176), (70, 134)], fill=coat)
    b.line((60, 120, 54, 172), fill=fold)
    b.line((48, 171, 58, 175), fill=red)
    b.ellipse((47, 173, 58, 185), fill=(236, 184, 158))
    save(body, 'teacher')
    rim(body, 'teacher', -1)


def student():
    """Tonight's student from behind: scarf, dark coat with gold tabs, the prism blade."""
    im, d = layer(170, 200)
    coat, fold, gold = (34, 36, 70), (52, 56, 102), (248, 184, 72)
    d.polygon([(46, 200), (50, 132), (60, 106), (76, 98), (108, 98), (122, 106), (132, 132), (138, 200)], fill=coat)
    for x0, x1 in ((70, 64), (92, 92), (112, 120)):
        d.line((x0, 118, x1, 200), fill=fold)
    d.rectangle((52, 160, 134, 164), fill=(22, 22, 44))
    d.rectangle((88, 159, 96, 165), fill=gold)
    # Right arm down, hand on the hilt; the blade rests point down.
    d.polygon([(118, 106), (134, 120), (142, 156), (132, 162), (118, 134)], fill=coat)
    d.rectangle((129, 148, 142, 152), fill=gold)
    d.ellipse((130, 154, 143, 167), fill=(236, 184, 158))
    d.polygon([(130, 168), (142, 168), (143, 176), (136, 200), (129, 176)], fill=(120, 214, 236))
    d.polygon([(136, 168), (142, 168), (143, 176), (136, 200)], fill=(224, 250, 255))
    d.rectangle((124, 165, 149, 168), fill=gold)
    d.polygon([(54, 108), (44, 126), (42, 160), (52, 164), (64, 132)], fill=coat)
    d.rectangle((42, 150, 54, 154), fill=gold)
    d.ellipse((41, 160, 53, 172), fill=(236, 184, 158))
    # Scarf, its tail lifted by the morning air.
    d.polygon([(66, 90), (118, 90), (124, 100), (108, 110), (76, 110), (60, 100)], fill=(118, 134, 206))
    d.line((64, 100, 120, 100), fill=(168, 184, 236))
    d.polygon([(70, 104), (56, 116), (34, 122), (18, 134), (24, 138), (44, 132), (64, 126), (82, 110)], fill=(96, 110, 184))
    d.line((66, 112, 28, 132), fill=(150, 166, 226))
    d.ellipse((50, 58, 60, 74), fill=(224, 166, 142))
    d.ellipse((124, 58, 134, 74), fill=(224, 166, 142))
    hair(d, 92, 52, 38, 38, (54, 58, 108), (80, 88, 150), (142, 156, 220),
         [(-35, -20, 10, 26), (-20, -44, 10, 22), (-2, -50, 11, 22), (16, -45, 10, 22), (33, -24, 10, 26), (-30, 12, 10, 24), (30, 12, 10, 24), (-12, 20, 11, 22), (10, 20, 11, 22)])
    save(im, 'student')
    rim(im, 'student', 1)


if __name__ == '__main__':
    room()
    desk()
    kid()
    teacher()
    student()
    # A contact sheet for a quick look, outside the game's assets.
    sheet = Image.new('RGBA', (W * 2, H * 2), (240, 140, 90, 255))
    wide = Image.new('RGBA', (W, H), (250, 150, 96, 255))
    for name, at in (('room', (0, 0)), ('desk', (0, 0)), ('kid', (165, 140)), ('teacher_arm', (35, 62))):
        part = Image.open(OUT / f'{name}.png')
        part = part.transpose(Image.FLIP_LEFT_RIGHT) if name == 'teacher_arm' else part
        wide.alpha_composite(part, at)
    dawn = Image.new('RGBA', (W, H), (250, 190, 160, 255))
    for name, at in (('room', (0, 0)), ('student', (104, 74)), ('teacher', (196, 62))):
        dawn.alpha_composite(Image.open(OUT / f'{name}.png'), at)
    sheet = Image.new('RGBA', (W * 2, H))
    sheet.paste(wide, (0, 0))
    sheet.paste(dawn, (W, 0))
    sheet.resize((W * 4, H * 2), 0).save(OUT.parents[2] / 'build/look25d/story-art.png')
