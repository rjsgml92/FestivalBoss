"""thunder.wav and storm_rise.wav for the last question. Synthesized from a fixed seed, no samples.
Run: python tools/make_storm_audio.py"""
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 48000
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = np.random.default_rng(404)


def band(x, kind, f):
    return sosfilt(butter(2, f, kind, fs=RATE, output='sos'), x)


def write(name, x, peak_db):
    x = x / np.abs(x).max() * 10 ** (peak_db / 20)
    with wave.open(str(OUT / name), 'wb') as w:
        w.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        w.writeframes(np.rint(x * 32767).astype('<i2').tobytes())
    print(name, round(len(x) / RATE, 2), 's')


t = np.arange(int(RATE * 1.5)) / RATE
noise = rng.standard_normal(len(t))
crack = band(noise, 'highpass', 1500) * np.exp(-t / 0.022)
for at, amount in ((0.045, 0.7), (0.09, 0.5), (0.16, 0.35)):
    n = int(at * RATE)
    crack[n:] += amount * band(rng.standard_normal(len(t) - n), 'highpass', 1200) * np.exp(-t[:len(t) - n] / 0.03)
roll = band(noise, 'lowpass', 170) * 7 * np.exp(-t / 0.42) * (1 + 0.5 * np.sin(2 * np.pi * 6.5 * t))
drop = np.sin(2 * np.pi * np.cumsum(42 + 70 * np.exp(-t / 0.05)) / RATE) * np.exp(-t / 0.28)
write('thunder.wav', np.tanh(1.3 * (0.75 * crack + roll + 1.1 * drop)) * np.minimum(1, (1.5 - t) / 0.2), -3)

# 2.1 seconds: a siren tritone and rising noise, cut dead just before the bolt.
t = np.arange(int(RATE * 2.1)) / RATE
u = t / 2.1
siren = sum(np.sign(np.sin(2 * np.pi * np.cumsum(f * (1 + u ** 2)) / RATE)) for f in (110, 155.6))
siren = band(siren, 'lowpass', 1400) * (0.6 + 0.4 * (np.sin(2 * np.pi * np.cumsum(3 + 9 * u) / RATE) > 0))
air = band(rng.standard_normal(len(t)), 'highpass', 900) * u ** 2
write('storm_rise.wav', (0.35 * siren * (0.25 + u) + 0.6 * air) * np.minimum(1, (2.04 - t).clip(0) / 0.02), -6)
