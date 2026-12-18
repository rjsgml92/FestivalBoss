"""Create the original Night Lab art and synthetic cue stems."""
from pathlib import Path
from math import exp, sin, tau
from random import Random
import struct
import wave
import zlib

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets/sprites"
AUDIO = ROOT / "assets/audio"
for directory in (SPRITES, AUDIO):
    directory.mkdir(parents=True, exist_ok=True)

SIZE = (640, 360)
layers = []
rng = Random(4821)


def new_layer(name):
    image = Image.new("RGBA", SIZE)
    layers.append((name, image))
    return ImageDraw.Draw(image)


floor = new_layer("01 Floor and painted lines")
floor.rectangle((0, 0, 639, 359), fill="#171b31")
floor.rectangle((17, 32, 622, 336), fill="#202b43")
for row, y in enumerate(range(35, 334, 12)):
    for column, x in enumerate(range(20, 622, 12)):
        tone = rng.choice(["#27334a", "#29354d", "#2b384f", "#2c3951"])
        floor.rectangle((x, y, min(x+10, 621), y+10), fill=tone)
        if (row + column) % 3 == 0:
            floor.line((x+1, y+1, x+5, y+1), fill="#344159")
floor.rectangle((42, 61, 597, 316), outline="#455c73")
floor.rectangle((45, 64, 594, 313), outline="#303e59")
floor.line((320, 67, 320, 310), fill="#3d5068")
for x in (49, 590):
    for y in (69, 303):
        floor.line((x-6, y, x+6, y), fill="#897556", width=2)
        floor.line((x, y-6, x, y+6), fill="#897556", width=2)
floor.ellipse((261, 80, 379, 124), outline="#465870", width=2)
floor.ellipse((270, 85, 370, 119), outline="#3c4d65")

walls = new_layer("02 Walls and windows")
walls.rectangle((0, 0, 639, 49), fill="#242239")
walls.rectangle((0, 46, 639, 53), fill="#13192d")
walls.rectangle((0, 45, 639, 46), fill="#525373")
for x in (17, 95, 173, 405, 483, 561):
    walls.rectangle((x, 9, x+60, 41), fill="#131927")
    walls.rectangle((x+2, 11, x+58, 38), fill="#283c59")
    walls.rectangle((x+4, 13, x+56, 26), fill="#3c526c")
    for p in range(9):
        bx = x+4+p*6
        height = rng.randrange(3, 13)
        walls.rectangle((bx, 36-height, bx+5, 37), fill="#212d43")
        if p % 3 == 0:
            walls.point((bx+2, 36-height+2), fill="#8c8498")
    walls.line((x+31, 11, x+31, 39), fill="#5c6283")
    walls.line((x+2, 39, x+58, 39), fill="#6d6585")
walls.rectangle((252, 8, 387, 43), fill="#11192a")
walls.rectangle((255, 10, 384, 40), fill="#835f59")
walls.rectangle((258, 12, 381, 36), fill="#23424a")
walls.line((263, 17, 299, 17), fill="#466765")
walls.line((263, 22, 287, 22), fill="#466765")
walls.line((341, 27, 372, 27), fill="#466765")
walls.line((258, 37, 381, 37), fill="#c3a18a")
for x in (0, 623):
    walls.rectangle((x, 53, x+16, 336), fill="#24253e")
    walls.line((x+8, 53, x+8, 336), fill="#3c415c")
walls.rectangle((0, 337, 639, 359), fill="#181d32")
walls.line((0, 337, 639, 337), fill="#5b546d", width=2)

furniture = new_layer("03 Desks and equipment")
for x in (26, 614):
    for y in (78, 115, 152, 189, 226, 263, 300):
        furniture.rectangle((x-13, y-5, x+13, y+23), fill="#141b2e")
        furniture.rectangle((x-12, y-5, x+12, y+11), fill="#665678")
        furniture.rectangle((x-12, y+12, x+12, y+18), fill="#3a344f")
        furniture.rectangle((x-9, y-9, x+9, y+4), fill="#151c30")
        furniture.rectangle((x-7, y-7, x+7, y+1), fill="#284b57")
        furniture.line((x-5, y-5, x+4, y-5), fill="#60acaa")
        furniture.line((x-5, y-3, x+1, y-3), fill="#417a85")
        furniture.rectangle((x-6, y+7, x+5, y+9), fill="#9a8ba3")
for x in (94, 546):
    furniture.rectangle((x-35, 330, x+35, 345), fill="#25243a")
    for left in range(x-33, x+32, 13):
        furniture.rectangle((left, 330, left+10, 340), fill="#483d58")
        furniture.line((left+2, 333, left+7, 333), fill="#756781")
furniture.rectangle((299, 333, 341, 358), fill="#0f1629")
furniture.line((299, 333, 341, 333), fill="#62546a")
furniture.line((320, 336, 320, 357), fill="#39435b")

lights = new_layer("04 Edge lights")
for x, y in ((28, 64), (612, 64), (28, 317), (612, 317)):
    lights.rectangle((x-5, y-3, x+5, y+4), fill="#41334b")
    lights.line((x-3, y, x+3, y), fill="#ebb48a", width=2)
for x in range(298, 344, 8):
    lights.line((x, 327, x+4, 332), fill="#af8d68", width=2)

composite = Image.new("RGBA", SIZE)
for _, image in layers:
    composite = Image.alpha_composite(composite, image)
composite.save(SPRITES / "night_lab.png")


def pack(fmt, *args):
    return struct.pack("<"+fmt, *args)


def chunk(kind, payload):
    return pack("IH", len(payload)+6, kind) + payload


chunks = []
for index, (name, image) in enumerate(layers):
    label = name.encode()
    chunks.append(chunk(0x2004, pack("HHHHHHB", 3, 0, 0, 0, 0, 0, 255) + bytes(3) + pack("H", len(label)) + label))
    cel = pack("HhhBHh", index, 0, 0, 255, 2, 0) + bytes(5)
    chunks.append(chunk(0x2005, cel + pack("HH", *SIZE) + zlib.compress(image.tobytes())))
frame = pack("IHHHHI", 16+sum(map(len, chunks)), 0xF1FA, len(chunks), 100, 0, len(chunks)) + b"".join(chunks)
header = pack("IHHHHHI", 128+len(frame), 0xA5E0, 1, *SIZE, 32, 1) + pack("H", 100)
header += bytes(14) + pack("BB", 1, 1)
(SPRITES / "night_lab.aseprite").write_bytes(header.ljust(128, b"\0") + frame)


def cue(name, beats, tail):
    rate = 44100
    points = []
    for i in range(int(rate*(max(note[0] for note in beats) + tail))):
        t = i / rate
        sample = 0.0
        for start, freq, end, gain in beats:
            age = t-start
            if age >= 0:
                attack = min(1.0, age/0.006)
                decay = exp(-7*age/tail)
                slope = (end-freq)/tail
                phase = tau*(freq*age+0.5*slope*age*age)
                sample += (sin(phase) + .25*sin(phase*2.01)) * attack * decay * gain
        points.append(round(max(-.85, min(.85, sample))*32767))
    with wave.open(str(AUDIO / (name+".wav")), "wb") as wav:
        wav.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        wav.writeframes(pack(str(len(points))+"h", *points))


cue("warning", [(0, 440, 470, .17), (.10, 620, 680, .19)], .19)
cue("swing", [(0, 260, 95, .22), (0, 1140, 300, .07)], .14)
cue("parry", [(0, 660, 990, .20), (.035, 1320, 1420, .16), (.076, 990, 1010, .13)], .27)
cue("hit", [(0, 153, 45, .35), (.027, 320, 80, .10)], .24)
