"""thunder.wav, exam_bolt.wav, exam_chain.wav and storm_rise.wav for the last question. Synthesized from a fixed seed, no samples.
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


def lightning(seconds, away, height, wander, tail):
    """Thunder the way it happens: a crooked channel, every few meters of it a small shock
    wave, heard later and duller the farther up it is. The tearing crack is the near part
    arriving at once; the rolling is the rest of the channel."""
    n = int(RATE * seconds)
    near, far = np.zeros(n), np.zeros(n)
    at = np.array([away, 0.0, 0.0])
    way = np.array([0.0, 0.0, 1.0])
    first = away / 340.0
    while at[2] < height:
        way = way * 0.86 + rng.normal(0, wander, 3) + np.array([0, 0, 0.14])
        at = at + way / np.linalg.norm(way) * 3.0
        r = np.linalg.norm(at)
        i = int((r / 340.0 - first) * RATE)
        if 0 <= i < n:
            loud = away / r * rng.uniform(0.3, 1.0) * (1.0 if rng.random() > 0.08 else 3.0)
            (near if r < away * 2.2 else far)[i] += loud * rng.choice([-1, 1])
    # One N-wave, 3 ms near and 14 ms far.
    out = np.zeros(n)
    for hits, ms, cut in ((near, 1.6, 9000), (far, 14, 700)):
        k = int(RATE * ms / 1000)
        wave_n = np.linspace(1, -1, k)
        out += band(np.convolve(hits, wave_n)[:n], 'lowpass', cut) * (1.0 if ms < 5 else 1.4)
    t = np.arange(n) / RATE
    tear = band(rng.standard_normal(n), 'bandpass', (700, 7000)) * np.exp(-t / 0.035) * (0.4 + 0.6 * (rng.random(n // 240 + 1) > 0.45).repeat(240)[:n])
    rumble = band(rng.standard_normal(n), 'bandpass', (38, 210))
    swell = np.interp(t, np.linspace(0, seconds, 14), rng.uniform(0.25, 1.0, 14))
    rumble *= swell * np.exp(-t / tail) * np.minimum(1, t / 0.03)
    boom = np.sin(2 * np.pi * np.cumsum(44 + 90 * np.exp(-t / 0.04)) / RATE) * np.exp(-t / 0.22)
    unit = lambda x: x / np.abs(x).max()
    x = 0.9 * unit(out) + 0.55 * unit(tear) + 0.75 * unit(rumble) + 0.8 * boom
    # The hall answers.
    m = int(RATE * 1.2)
    room = rng.standard_normal(m) * np.exp(-np.arange(m) / RATE / 0.3)
    wet = np.convolve(x[:m], band(room, 'lowpass', 1800))[:n] if n <= m else np.fft.irfft(np.fft.rfft(x, 2 * n) * np.fft.rfft(band(room, 'lowpass', 1800), 2 * n))[:n]
    x = np.tanh(1.8 * (x + 0.35 * unit(wet)))
    return x * np.minimum(1, (seconds - t) / (seconds * 0.25))


write('thunder.wav', lightning(3.2, 60.0, 900.0, 0.34, 0.95), -2)
write('exam_bolt.wav', lightning(0.9, 22.0, 200.0, 0.3, 0.22), -3)

# A chain thrown out and snapped tight: quick iron links speeding up, then one heavy clank.
t = np.arange(int(RATE * 0.75)) / RATE
x = 0.5 * band(rng.standard_normal(len(t)), 'bandpass', (500, 3000)) * np.interp(t, [0, 0.1, 0.16, 0.75], [0.2, 1, 0, 0])


def iron(at, loud, base, ring):
    i = int(at * RATE)
    u = t[:len(t) - i]
    for ratio, share in ((1, 1), (1.52, .7), (2.31, .5), (3.17, .3)):
        x[i:] += loud * share * np.sin(2 * np.pi * base * ratio * u + rng.uniform(0, 6)) * np.exp(-u * ratio / ring)


for at in np.concatenate([np.cumsum(np.linspace(0.02, 0.008, 9)), 0.17 + np.cumsum(rng.uniform(0.02, 0.06, 7))]):
    iron(at, 0.16 if at < 0.13 else 0.09, rng.uniform(620, 1050), 0.03)
iron(0.115, 0.55, 410, 0.12)
i = int(0.115 * RATE)
u = t[:len(t) - i]
x[i:] += 1.1 * np.sin(2 * np.pi * np.cumsum(55 + 110 * np.exp(-u / 0.03)) / RATE) * np.exp(-u / 0.1)
write('exam_chain.wav', np.tanh(1.3 * x) * np.minimum(1, (0.75 - t) / 0.1), -3)

# 2.1 seconds: a siren tritone and rising noise, cut dead just before the bolt.
t = np.arange(int(RATE * 2.1)) / RATE
u = t / 2.1
siren = sum(np.sign(np.sin(2 * np.pi * np.cumsum(f * (1 + u ** 2)) / RATE)) for f in (110, 155.6))
siren = band(siren, 'lowpass', 1400) * (0.6 + 0.4 * (np.sin(2 * np.pi * np.cumsum(3 + 9 * u) / RATE) > 0))
air = band(rng.standard_normal(len(t)), 'highpass', 900) * u ** 2
write('storm_rise.wav', (0.35 * siren * (0.25 + u) + 0.6 * air) * np.minimum(1, (2.04 - t).clip(0) / 0.02), -6)
