"""Student cues: the knockdown (docs/25d-round2-spec.md section 4) and the heal chime.
Original synthesis.

Run with Python, NumPy and SciPy:  python tools/make_player_cues.py
Writes 48 kHz mono 16-bit WAVs to assets/audio/. No samples or sound banks.
"""
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio'
RATE = 48000
rng = np.random.default_rng(4410)


def seconds(d):
    return np.arange(int(round(d * RATE))) / RATE


def db(x):
    return 10 ** (x / 20)


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, (lo, hi), fs=RATE, btype='bandpass', output='sos'), x)


def high(x, f, order=2):
    return sosfilt(butter(order, f, fs=RATE, btype='highpass', output='sos'), x)


def fade(x, a=0.002, r=0.01):
    n = len(x)
    env = np.ones(n)
    ai, ri = max(1, int(a * RATE)), max(1, int(r * RATE))
    env[:ai] = np.linspace(0, 1, ai)
    env[-ri:] = np.minimum(env[-ri:], np.linspace(1, 0, ri))
    return x * env


def place(buf, start, x, gain):
    i = int(round(start * RATE))
    end = min(len(buf), i + len(x))
    buf[i:end] += gain * x[:end - i]


def peak(x, level):
    return x / max(1e-9, np.abs(x).max()) * db(level)


def swept_noise(d, f0, f1, q=0.35):
    """Noise through a band that glides from f0 to f1, built from short overlapping blocks."""
    t = seconds(d)
    n = rng.standard_normal(len(t))
    out = np.zeros_like(n)
    block = 480
    win = np.hanning(block * 2)
    for s in range(0, len(n) - block, block):
        u = s / len(n)
        f = f0 * (f1 / f0) ** u
        seg = band(n[max(0, s - block):s + block], f * (1 - q), f * (1 + q))
        seg = seg[-block * 2:] if len(seg) >= block * 2 else np.pad(seg, (block * 2 - len(seg), 0))
        lo = s - block
        a, b = max(0, lo), min(len(out), lo + block * 2)
        out[a:b] += (seg * win)[a - lo:b - lo]
    return out


def slide():
    """Thrown back: a 10 ms 3 kHz crack, then the shoes skid along the floor."""
    buf = np.zeros(int(0.34 * RATE))
    crack = high(rng.standard_normal(int(0.010 * RATE)), 3000) * np.exp(-seconds(0.010) * 300)
    place(buf, 0.0, peak(crack, -6), 1.0)
    skid = swept_noise(0.25, 800, 300) * np.exp(-seconds(0.25) * 5)
    skid = fade(skid, 0.012, 0.06)
    place(buf, 0.012, peak(skid, -18), 1.0)
    # Cloth snap as the body leaves the ground.
    cloth = band(rng.standard_normal(int(0.05 * RATE)), 900, 4200) * np.exp(-seconds(0.05) * 70)
    place(buf, 0.004, peak(cloth, -20), 1.0)
    return buf


def thud():
    """Body meets the floor: 90 -> 50 Hz body over 80 ms, a cloth burst, then a few ticks."""
    buf = np.zeros(int(0.30 * RATE))
    t = seconds(0.08)
    f = 90 * (50 / 90) ** (t / t[-1])
    body = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 26)
    body = np.tanh(body * 1.6)
    place(buf, 0.0, peak(fade(body, 0.001, 0.02), -8), 1.0)
    cloth = band(rng.standard_normal(int(0.03 * RATE)), 600, 5000) * np.exp(-seconds(0.03) * 90)
    place(buf, 0.0, peak(cloth, -14), 1.0)
    for k in range(5):
        tick = high(rng.standard_normal(int(0.006 * RATE)), 2500) * np.exp(-seconds(0.006) * 700)
        place(buf, 0.03 + k * 0.028 + rng.uniform(0, 0.012), peak(tick, -27 - 2 * k), 1.0)
    return buf


def square(f, d, top=9000):
    t = seconds(d)
    x = np.zeros_like(t)
    h = 1
    while h * f < top:
        x += np.sin(2 * np.pi * f * h * t) / h
        h += 2
    return x


def dazed():
    """Little dizzy chips: band-limited squares alternating 1.8 / 2.2 kHz, 60 ms each."""
    buf = np.zeros(int(0.32 * RATE))
    for k in range(5):
        chip = square(1800 if k % 2 == 0 else 2200, 0.05)
        chip = fade(chip, 0.003, 0.025)
        place(buf, k * 0.06, peak(chip, -24), 1.0)
    return buf


def rise():
    """Getting up: a breath through 600 / 1200 Hz formants, then a foot planted."""
    buf = np.zeros(int(0.26 * RATE))
    n = rng.standard_normal(int(0.12 * RATE))
    breath = band(n, 520, 700) + 0.6 * band(n, 1050, 1350) + 0.15 * band(n, 2400, 3200)
    env = np.sin(np.pi * np.linspace(0, 1, len(breath))) ** 1.5
    place(buf, 0.0, peak(breath * env, -20), 1.0)
    t = seconds(0.04)
    step = np.sin(2 * np.pi * 120 * t) * np.exp(-t * 80)
    step += 0.4 * high(rng.standard_normal(len(t)), 2000) * np.exp(-t * 400)
    place(buf, 0.10, peak(fade(step, 0.0005, 0.01), -14), 1.0)
    return buf


def heal():
    """Health restored: a bright rising D major arpeggio of FM bells over a soft upward
    whoosh and a shimmer, so a heal is heard even in the middle of a fight."""
    buf = np.zeros(int(0.75 * RATE))
    for k, midi in enumerate((74, 78, 81, 86)):
        f = 440 * 2 ** ((midi - 69) / 12)
        t = seconds(0.42)
        mod = np.sin(2 * np.pi * f * 3.5 * t) * 1.6 * np.exp(-t * 18)
        bell = np.sin(2 * np.pi * f * t + mod) * np.exp(-t * 7)
        bell += 0.3 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t * 11)
        place(buf, k * 0.055, peak(fade(bell, 0.002, 0.08), -12 - k * 0.5), 1.0)
    whoosh = swept_noise(0.32, 700, 3200, 0.5)
    whoosh *= np.sin(np.pi * np.linspace(0, 1, len(whoosh)))
    place(buf, 0.0, peak(whoosh, -22), 1.0)
    t = seconds(0.6)
    shimmer = band(rng.standard_normal(len(t)), 6000, 11000) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t))
    shimmer *= np.exp(-t * 5) * np.minimum(1, t / 0.05)
    place(buf, 0.04, peak(shimmer, -26), 1.0)
    return buf


def strike_heavy():
    """Weight under the third blow: a falling low drum and a short crack. Kept below 400 Hz
    after the first 30 ms, so attack warnings stay clear above it."""
    t = seconds(0.34)
    pitch = 46 + 104 * np.exp(-t * 26)
    drum = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * 11)
    drum = np.tanh(drum * 2.2)
    buf = 0.8 * fade(drum, 0.001, 0.05)
    crack = band(np.random.default_rng(77).standard_normal(len(seconds(0.03))), 900, 4200) * np.exp(-seconds(0.03) * 130)
    place(buf, 0.0, peak(crack, -5), 1.0)
    return peak(buf, -3)


def shockwave():
    """The domain wave rolling away over the floor: a low push, then air that darkens as it
    gets farther. Broad and soft, so the guitar drop on the same beat stays in front."""
    global rng
    kept, rng = rng, np.random.default_rng(815)
    d = 1.7
    t = seconds(d)
    buf = np.zeros(len(t))
    low = np.sin(2 * np.pi * np.cumsum(34 + 52 * np.exp(-t / 0.16)) / RATE) * np.exp(-t / 0.42)
    buf += 0.9 * np.tanh(1.6 * low) * np.minimum(1, t / 0.006)
    # Small speakers have no 40 Hz: the same push an octave and a half up.
    buf += 0.35 * np.sin(2 * np.pi * np.cumsum(92 + 120 * np.exp(-t / 0.10)) / RATE) * np.exp(-t / 0.22)
    front = swept_noise(d, 2600, 170, 0.6)
    front = peak(front, 0) * np.minimum(1, t / 0.05) * np.exp(-t / 0.40)
    buf += 0.55 * front * (1 + 0.35 * np.sin(2 * np.pi * (15 - 6 * t / d) * t))
    # It meets the walls and comes back once, duller.
    back = swept_noise(0.9, 700, 140, 0.5)
    back = peak(fade(back, 0.18, 0.4), 0)
    place(buf, 0.55, back, 0.13)
    rng = kept
    return peak(fade(buf, 0.001, 0.25), -3)


def write(name, data):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        w.writeframes(np.rint(np.clip(data, -1, 1) * 32767).astype('<i2').tobytes())
    print(name, f'{len(data) / RATE:.3f}s', f'peak {20 * np.log10(np.abs(data).max() + 1e-9):.1f} dBFS')


if __name__ == '__main__':
    write('down_slide', slide())
    write('down_thud', thud())
    write('down_dazed', dazed())
    write('down_rise', rise())
    write('heal', heal())
    write('strike_heavy', strike_heavy())
    write('shockwave', shockwave())
