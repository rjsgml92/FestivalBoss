"""Build the original radio interference cue for the opening cut-in."""
from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
import wave

rate = 44100
noise = Random(924)
previous = 0.0
samples = array("h")
for sample in range(round(rate * 0.91)):
    t = sample / rate
    dry = noise.uniform(-1.0, 1.0)
    previous += (dry - previous) * 0.32
    value = 0.0
    for start, duration, level in ((0, 0.092, 0.29), (0.124, 0.125, 0.31), (0.335, 0.21, 0.3)):
        age = t - start
        if 0 < age < duration:
            envelope = min(age / 0.009, 1.0) * (1 - age / duration) ** 1.5
            value += level * envelope * (0.8 * (dry - previous) + previous)
    age = t - 0.255
    if age > 0:
        value += min(age * 150, 1) * exp(-14 * age) * (
            0.26 * sin(2 * pi * (72 * age + 3 * (1 - exp(-20 * age))))
            + 0.12 * (dry - previous)
        )
    samples.append(round(32767 * value * min(1, (0.91-t) * 70)))

output = Path(__file__).resolve().parents[1] / "assets/audio/signal_intro.wav"
with wave.open(str(output), "wb") as cue:
    cue.setparams((1, 2, rate, 0, "NONE", "not compressed"))
    cue.writeframes(samples.tobytes())
