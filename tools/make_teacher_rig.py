"""Cuts assets/sprites/instructor.png into parts for the moving teacher (teacher_rig.gd).
Output instructor_rig.png, 64x64 cels:
  0 body without arms | 1 eyes open, 2 blink, 3 lens glint, 4 eyes shut
  5-8 left arm down, half, out, up | 9-12 right arm the same | 13 right arm with the microphone
  14 lenses warm | 15 lenses burning
The arms down, out and with the microphone are the original pixels; half and up are painted
here with the same palette, thickness and hand. Run: python tools/make_teacher_rig.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parents[1] / 'assets/sprites'
sheet = np.array(Image.open(HERE / 'instructor.png').convert('RGBA'))
INK, COAT, DARK = (11, 10, 28), (50, 48, 88), (28, 25, 51)
SKIN, LIT, SHADE, RED, ICE = (255, 230, 219), (255, 242, 205), (193, 120, 131), (255, 32, 76), (151, 234, 255)


def cel(i):
    return sheet[:, i * 64:i * 64 + 64].copy()


def armless():
    """The two-handed casting cel, whose raised arms leave the coat complete below them."""
    f = cel(5)
    cut = {y: 14 for y in range(26, 32)} | {32: 15, 33: 16, 34: 19} | {y: 20 for y in range(35, 44)}
    for y, x in cut.items():
        f[y, :x + 1] = 0
        f[y, 63 - x:] = 0
    return f


BODY = armless()


def head(i, drop=0):
    f = np.roll(cel(i), -drop, axis=0)
    out = np.zeros_like(f)
    out[:29] = f[:29]
    for y in range(29, 36):
        r, g, b, a = (f[y, :, k].astype(int) for k in range(4))
        skin = np.where((a > 0) & (r > 180) & (g > 100) & (r > b))[0]
        skin = skin[(skin >= 17) & (skin <= 46)]
        if len(skin):
            out[y, skin[0]:skin[-1] + 1] = f[y, skin[0]:skin[-1] + 1]
    out[:, :11] = 0
    out[:, 53:] = 0
    return out


def arm(i, left):
    """What the original cel has on that side and the armless body does not."""
    f = cel(i)
    keep = np.any(f != BODY, axis=2) & (f[..., 3] > 0)
    keep[:21 if i == 3 else 26] = False
    keep[56:] = False
    if left:
        keep[:, 24:] = False
    else:
        keep[:, :40] = False
        keep[:29, :49 if i == 3 else 53] = False
    f[~keep] = 0
    return f


def paint(points, hand, left, lit=1):
    """An arm along shoulder, elbow, wrist: tapered sleeve, outline, lit edge, cuff, hand."""
    yy, xx = np.mgrid[0:64, 0:64].astype(float)
    sleeve = np.zeros((64, 64), bool)
    side = np.zeros((64, 64))
    for (a, b, r0, r1) in points:
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        t = np.clip(((xx - a[0]) * d[0] + (yy - a[1]) * d[1]) / (d @ d), 0, 1)
        dist = np.hypot(xx - a[0] - d[0] * t, yy - a[1] - d[1] * t)
        r = r0 + (r1 - r0) * t
        sleeve |= dist <= r
        side = np.where(dist <= r, ((xx - a[0]) * d[1] - (yy - a[1]) * d[0]) / np.hypot(*d) / r, side)
    side *= lit
    out = np.zeros((64, 64, 4), np.uint8)

    def grow(m):
        p = np.pad(m, 1)
        return p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    hx, hy = hand
    palm = np.zeros((64, 64), bool)
    palm[hy:hy + 5, hx:hx + 4] = True
    out[grow(sleeve) | grow(palm)] = INK + (255,)
    out[sleeve] = COAT + (255,)
    out[sleeve & (side * (1 if left else -1) < -0.55)] = DARK + (255,)
    # A cuff of the piping color where the sleeve meets the hand.
    out[grow(grow(palm)) & sleeve] = RED + (255,)
    edge = sleeve & (side * (1 if left else -1) > 0.62) & ~grow(grow(palm))
    out[edge] = (ICE if left else (147, 71, 84)) + (255,)
    out[grow(palm) & ~palm & ~sleeve] = INK + (255,)
    out[palm] = SKIN + (255,)
    out[hy, hx:hx + 4] = LIT + (255,)
    out[hy + 4, hx:hx + 4] = SHADE + (255,)
    return out


def heated(face, core, rim_tone):
    """The two lenses lit from inside; the skin stays as it is."""
    f = face.copy()
    lens = {(255, 240, 229), (255, 255, 255), (241, 251, 255)}
    for cx in (25.5, 38.5):
        for y in range(18, 31):
            for x in range(int(cx) - 6, int(cx) + 8):
                if tuple(int(v) for v in f[y, x, :3]) in lens:
                    f[y, x, :3] = core if np.hypot(x - cx, y - 24) < 3 else rim_tone
    return f


glint = head(2)
half_l = paint([((18, 38), (13, 42), 3.6, 3.2), ((13, 42), (11, 43), 3.2, 2.6)], (6, 41), True, -1)
half_r = paint([((45, 38), (50, 42), 3.6, 3.2), ((50, 42), (52, 43), 3.2, 2.6)], (54, 41), False, -1)
up_l = paint([((19, 40), (11, 34), 4.2, 3.4), ((11, 34), (8, 24), 3.4, 2.3)], (5, 16), True)
up_r = paint([((44, 40), (52, 34), 4.2, 3.4), ((52, 34), (55, 24), 3.4, 2.3)], (55, 16), False)
cels = [BODY, head(0), head(1), glint, head(4, 3),
        arm(0, True), half_l, arm(5, True), up_l,
        arm(0, False), half_r, arm(5, False), up_r, arm(3, False),
        heated(glint, (255, 176, 150), (255, 104, 108)), heated(glint, (255, 232, 190), (255, 40, 72))]
Image.fromarray(np.concatenate(cels, axis=1)).save(HERE / 'instructor_rig.png')


def over(*parts):
    im = Image.new('RGBA', (64, 64))
    for p in parts:
        im.alpha_composite(Image.fromarray(p))
    return np.array(im)


for i, l, r, h in ((0, 5, 9, 1), (5, 7, 11, 3)):
    print('cel', i, 'rebuilt, pixels off:', int(np.any(over(BODY, cels[h], cels[l], cels[r]) != cel(i), axis=2).sum()))
rows = [over(BODY, cels[1], cels[5 + k], cels[9 + k]) for k in range(4)]
rows += [over(BODY, cels[1], cels[5], cels[13]), over(BODY, cels[14], cels[5], cels[11]), over(BODY, cels[15], cels[5], cels[11]), cel(0)]
s = Image.new('RGBA', (512, 64), (90, 90, 120, 255))
s.alpha_composite(Image.fromarray(np.concatenate(rows, axis=1)))
Path(__file__).resolve().parents[1].joinpath('build/look25d').mkdir(parents=True, exist_ok=True)
s.crop((0, 0, 512, 64)).resize((2048, 256), 0).save(Path(__file__).resolve().parents[1] / 'build/look25d/rig-parts.png')
