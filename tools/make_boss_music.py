"""Two boss themes and the domain-expansion stinger (docs/25d-round2-spec.md section 2).

Original scores, synthesized with NumPy and SciPy. No samples, loops or sound banks.

  python tools/make_boss_music.py

Writes to assets/audio/ (48 kHz stereo 16-bit):
  night_exam.wav       phase 1 "야간 실기"  128 BPM, D minor, 64 bars; loops from bar 5
  system_override.wav  phase 2 "SYSTEM OVERRIDE" 150 BPM, D Phrygian dominant; a 3.44 s
                       stinger head (transition 0.50 s .. 3.94 s), then 48 bars; loops from bar 9
  override_final.wav   phase 2 last-30-seconds layer, same length and loop point
  power_down.wav       the phase 1 song's power-down thud at the start of the transition
Loop starts are printed in samples; the matching .import files carry them.
"""
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt, lfilter, fftconvolve, resample_poly

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio'
SR = 48000
PAD = 7.0
rng = np.random.default_rng(1218)

NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(name):
    """'C#5', 'Eb4', 'F#4', 'A1' -> MIDI number."""
    pc = NAMES[name[0]]
    rest = name[1:]
    while rest and rest[0] in '#b':
        pc += 1 if rest[0] == '#' else -1
        rest = rest[1:]
    return (int(rest) + 1) * 12 + pc


def hz(m):
    return 440.0 * 2 ** ((np.asarray(m, dtype=float) - 69) / 12)


def secs(d):
    return np.arange(max(1, int(round(d * SR)))) / SR


def db(x):
    return 10 ** (x / 20)


# ---------------------------------------------------------------- oscillators

def _blep(t, dt):
    y = np.zeros_like(t)
    m = t < dt
    x = t[m] / dt[m]
    y[m] = x + x - x * x - 1
    m = t > 1 - dt
    x = (t[m] - 1) / dt[m]
    y[m] = x * x + x + x + 1
    return y


def phase(freq, n, start=None):
    dt = np.broadcast_to(np.asarray(freq, dtype=float), (n,)) / SR
    ph = np.cumsum(dt) + (rng.random() if start is None else start)
    return ph % 1.0, dt


def saw(freq, n, start=None):
    ph, dt = phase(freq, n, start)
    return 2 * ph - 1 - _blep(ph, dt)


def pulse(freq, n, width=0.5, start=None):
    ph, dt = phase(freq, n, start)
    a = 2 * ph - 1 - _blep(ph, dt)
    p2 = (ph + width) % 1.0
    b = 2 * p2 - 1 - _blep(p2, dt)
    return a - b


def sine(freq, n, start=0.0):
    ph, _ = phase(freq, n, start)
    return np.sin(2 * np.pi * ph)


def tri(freq, n):
    ph, _ = phase(freq, n, 0.0)
    return 4 * np.abs(ph - 0.5) - 1


# ---------------------------------------------------------------- filters

def lp(x, f, order=2):
    return sosfilt(butter(order, min(f, SR * 0.45), 'low', fs=SR, output='sos'), x, axis=0)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x, axis=0)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, (lo, min(hi, SR * 0.45)), 'band', fs=SR, output='sos'), x, axis=0)


def peaking(x, f0, gain_db, q):
    a = 10 ** (gain_db / 40)
    w = 2 * np.pi * f0 / SR
    alpha = np.sin(w) / (2 * q)
    b = [1 + alpha * a, -2 * np.cos(w), 1 - alpha * a]
    den = [1 + alpha / a, -2 * np.cos(w), 1 - alpha / a]
    return lfilter(np.array(b) / den[0], np.array(den) / den[0], x, axis=0)


def tv_lp(x, cutoff, block=256):
    """Low-pass whose cutoff follows an array (per sample), processed in blocks."""
    out = np.empty_like(x)
    zi = None
    for i in range(0, len(x), block):
        c = float(np.clip(cutoff[min(i, len(cutoff) - 1)], 30, SR * 0.45))
        sos = butter(2, c, 'low', fs=SR, output='sos')
        if zi is None:
            zi = np.zeros((sos.shape[0], 2) + x.shape[1:])
        out[i:i + block], zi = sosfilt(sos, x[i:i + block], axis=0, zi=zi)
    return out


def formant(x, peaks):
    """Parallel band-passes (centre Hz, Q, gain) for a sung vowel."""
    y = np.zeros_like(x)
    for f, q, g in peaks:
        bw = f / q
        y += g * bp(x, f - bw / 2, f + bw / 2)
    return y


VOWEL_O = [(570, 6, 1.0), (840, 8, 0.7), (2410, 10, 0.25)]
VOWEL_A = [(730, 6, 1.0), (1090, 8, 0.8), (2440, 10, 0.3)]


def crush(x, bits, rate):
    hold = max(1, int(round(SR / rate)))
    y = np.repeat(x[::hold], hold)[:len(x)]
    steps = 2 ** (bits - 1)
    return np.round(y * steps) / steps


# ---------------------------------------------------------------- envelopes

def env_adsr(n, a, d, s, r, gate):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4) * 3))
    rel = t > gate
    e[rel] = e[rel] * np.exp(-(t[rel] - gate) / max(r, 1e-4) * 3)
    return e


def edge(x, a=0.002, r=0.01):
    n = len(x)
    e = np.ones(n)
    ai, ri = max(1, int(a * SR)), max(1, int(r * SR))
    e[:ai] = np.linspace(0, 1, min(ai, n))[:min(ai, n)]
    e[-ri:] = np.minimum(e[-ri:], np.linspace(1, 0, min(ri, n)))
    return x * (e if x.ndim == 1 else e[:, None])


# ---------------------------------------------------------------- song buffer

class Song:
    def __init__(self, bpm, bars, head=0.0, loop_bar=1):
        self.step = 60.0 / bpm / 4
        self.bar = self.step * 16
        self.head = head
        self.bars = bars
        self.length = head + bars * self.bar
        self.n = int(round(self.length * SR))
        self.loop = int(round((head + (loop_bar - 1) * self.bar) * SR))
        self.tracks = {}
        self.kicks = []

    def at(self, bar, step=0.0):
        return self.head + (bar - 1) * self.bar + step * self.step

    def track(self, name):
        if name not in self.tracks:
            self.tracks[name] = np.zeros((self.n + int(PAD * SR), 2))
        return self.tracks[name]

    def put(self, name, time, x, gain=1.0, pan=0.0, human=True):
        if human:
            time += rng.uniform(-0.004, 0.004)
            gain *= rng.uniform(0.92, 1.08)
        buf = self.track(name)
        i = int(round(time * SR))
        if i < 0:
            x = x[-i:]
            i = 0
        if x.ndim == 1:
            a = (pan + 1) * np.pi / 4
            x = x[:, None] * np.array([np.cos(a), np.sin(a)]) * np.sqrt(2)
        end = min(len(buf), i + len(x))
        buf[i:end] += gain * x[:end - i]


# ---------------------------------------------------------------- shared drums

def kick(start_hz, end_hz, drop, tau, punch=0.0):
    t = secs(0.5)
    f = end_hz + (start_hz - end_hz) * np.exp(-t / drop)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau)
    click = hp(rng.standard_normal(int(0.003 * SR)), 2000) * np.linspace(1, 0, int(0.003 * SR))
    x[:len(click)] += 0.35 * click
    if punch:
        sq = np.sign(np.sin(2 * np.pi * 55 * t)) * np.exp(-t / 0.03) * punch
        x = np.tanh(1.6 * (x + sq))
    return edge(x, 0.0005, 0.03)


def snare(body=190, tau=0.09, room=True):
    t = secs(0.32)
    n = rng.standard_normal(len(t))
    x = bp(n, 180, 8000) * np.exp(-t / tau) * 0.9
    x += np.sin(2 * np.pi * body * t) * np.exp(-t / 0.06)
    if room:
        for d in (0.011, 0.023):
            k = int(d * SR)
            x[k:] += db(-9) * x[:-k]
        x *= np.where(t < 0.16, 1.0, np.exp(-(t - 0.16) / 0.02))
    return edge(np.tanh(1.3 * x))


def clap():
    x = np.zeros(int(0.25 * SR))
    for k in range(3):
        burst = bp(rng.standard_normal(int(0.010 * SR)), 900, 1600) * np.linspace(1, 0.3, int(0.010 * SR))
        i = int(k * 0.011 * SR)
        x[i:i + len(burst)] += burst
    tail = bp(rng.standard_normal(int(0.2 * SR)), 900, 2200) * np.exp(-secs(0.2) / 0.05)
    x[int(0.033 * SR):int(0.033 * SR) + len(tail)] += 0.6 * tail
    return x


def hat(open_=False, chip=0.3, bits=4, rate=22000):
    tau = 0.12 if open_ else 0.025
    t = secs(0.45 if open_ else 0.12)
    x = hp(rng.standard_normal(len(t)), 7000) * np.exp(-t / tau)
    if chip:
        x = (1 - chip) * x + chip * crush(x, bits, rate)
    return edge(x, 0.0005)


def ride():
    t = secs(0.9)
    x = 0.5 * hp(rng.standard_normal(len(t)), 5000) * np.exp(-t / 0.35)
    for f in (3520, 4680, 5960, 7370):
        x += 0.12 * np.sign(np.sin(2 * np.pi * f * t)) * np.exp(-t / 0.5)
    return edge(bp(x, 2500, 12000), 0.0005)


def crash(length=1.4):
    t = secs(length)
    x = hp(rng.standard_normal(len(t)), 3500) * np.exp(-t / (length * 0.45))
    for f in (4210, 5370, 6290, 7580, 9130):
        x += 0.08 * np.sign(np.sin(2 * np.pi * f * t + rng.random() * 6)) * np.exp(-t / (length * 0.4))
    return edge(x, 0.001, 0.2)


def tom(f):
    t = secs(0.4)
    x = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.6 * np.exp(-t / 0.03))) / SR) * np.exp(-t / 0.16)
    x += 0.2 * bp(rng.standard_normal(len(t)), 600, 4000) * np.exp(-t / 0.02)
    return edge(x)


def click():
    t = secs(0.012)
    x = hp(rng.standard_normal(len(t)), 2500) * np.exp(-t / 0.0025)
    x += 0.3 * np.sin(2 * np.pi * rng.uniform(1400, 1800) * t) * np.exp(-t / 0.004)
    return x


# ---------------------------------------------------------------- instruments

def guitar(root, dur, mute, drive=8.0, side=0):
    """Distorted power chord (root, fifth, octave), three detuned saws per string."""
    n = int((dur + (0.02 if mute else 0.25)) * SR)
    x = np.zeros(n)
    for k, iv in enumerate((0, 7, 12)):
        for cents in ((-7, 0, 7) if side == 0 else (-9, 2, 6)):
            f = hz(root + iv + cents / 100 + side * 0.03)
            x += saw(f, n) * (1.0 - 0.18 * k)
    pick = bp(rng.standard_normal(n), 800, 5000) * np.exp(-secs(n / SR) / 0.008)
    x = np.tanh(drive * (x / 9 + 0.15 * pick))
    t = secs(n / SR)
    if mute:
        x = x * np.where(t < 0.07, 1.0, np.exp(-(t - 0.07) / 0.025))
    else:
        x = x * np.exp(-t / max(dur * 1.6, 0.3)) * np.where(t < dur, 1.0, np.exp(-(t - dur) / 0.05))
    return edge(x, 0.001, 0.02)


def pick_slide(dur=0.85):
    """The pick scraped down the wound low strings ("지이잉"): the windings tick at a rate
    that falls as the pick slides, a gritty descending whistle over the open low strings."""
    n = int(dur * SR)
    t = secs(dur)
    u = t / dur
    ticks = saw(2600 * 0.2 ** u, n)
    grit = bp(rng.standard_normal(n), 1500, 7000)
    ring = saw(hz(38), n) + saw(hz(45), n)
    x = np.tanh(6 * (0.25 * ticks * (0.6 + 0.4 * np.abs(grit)) + 0.08 * grit + 0.15 * ring))
    env = np.minimum(1, t / 0.03) * np.where(u < 0.8, 0.7 + 0.3 * u, np.exp(-(u - 0.8) / 0.08))
    return edge(x * env, 0.002, 0.03)


def squeal(note, dur):
    """A pinched harmonic ("지잉~"): scoops up a whole step into pitch, sings with a wide
    vibrato, then dives off at the end."""
    n = int((dur + 0.35) * SR)
    t = secs(n / SR)
    m = midi(note)
    bend = -2.0 * np.exp(-t / 0.05)
    vib = 0.45 * np.sin(2 * np.pi * 6.2 * t) * np.clip((t - 0.18) / 0.15, 0, 1)
    dive = -7.0 * np.clip((t - dur) / 0.35, 0, 1) ** 2
    f = hz(m + bend + vib + dive)
    x = saw(f, n) + 0.6 * saw(f * 1.003, n) + 0.4 * pulse(f * 0.5, n, 0.3)
    x = peaking(np.tanh(4.5 * x), float(hz(m)), 6, 2)
    env = np.minimum(1, t / 0.006) * np.where(t < dur, 1.0 - 0.25 * t / dur, 0.75 * np.exp(-(t - dur) / 0.2))
    return edge(x * env, 0.001, 0.05)


def cab(x, lowpass=6000):
    """Closed 4x12 cabinet with a close mic: tight lows, a 2.5 kHz bite, a scooped 400 Hz."""
    y = hp(x, 110, 2)
    y = peaking(y, 2500, 6, 0.9)
    y = peaking(y, 400, -3, 0.9)
    return lp(y, lowpass, 4)


def bass_saw(note, dur, drive=2.5):
    n = int((dur + 0.03) * SR)
    f = hz(note)
    x = saw(f, n) + db(-12) * pulse(f / 2, n, 0.5)
    cut = 600 + 800 * np.exp(-np.arange(n) / SR / 0.08 * 3)
    x = tv_lp(x, cut)
    x = np.tanh(drive * x * 0.6) / np.tanh(drive * 0.6)
    t = secs(n / SR)
    return edge(x * np.where(t < dur, 1.0, np.exp(-(t - dur) / 0.01)), 0.002, 0.015)


def bass_fm(note, dur):
    n = int((dur + 0.03) * SR)
    f = hz(note)
    t = secs(n / SR)
    index = 0.8 + 2.2 * np.exp(-t / 0.04)
    x = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * t))
    x += db(-10) * lp(saw(f, n), 900)
    x = np.tanh(1.8 * x) * np.where(t < dur, 1.0, np.exp(-(t - dur) / 0.01))
    return edge(x, 0.002, 0.015)


def lead_pulse(notes, step_s):
    """Monophonic pulse lead: portamento 30 ms, vibrato after 150 ms, ADSR 2/80/0.7/60."""
    total = sum(d for _, d, _ in notes) * step_s + 0.3
    n = int(total * SR)
    freq = np.zeros(n)
    width = np.full(n, 0.25)
    amp = np.zeros(n)
    prev = None
    pos = 0.0
    for note, d, accent in notes:
        i0 = int(pos * SR)
        dur = d * step_s
        if note is not None:
            m = midi(note)
            seg = int((dur + 0.06) * SR)
            t = np.arange(min(seg, n - i0)) / SR
            target = m + 0.15 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.15) / 0.1, 0, 1)
            if prev is not None:
                target = target + (prev - m) * np.exp(-t / 0.012)
            freq[i0:i0 + len(t)] = hz(target)
            width[i0:i0 + len(t)] = 0.125 if accent else 0.25
            amp[i0:i0 + len(t)] = np.maximum(amp[i0:i0 + len(t)], env_adsr(len(t), 0.002, 0.08, 0.7, 0.06, dur))
            prev = m
        pos += dur
    freq[freq == 0] = 220.0
    ph, dt = phase(freq, n, 0.0)
    a = 2 * ph - 1 - _blep(ph, dt)
    p2 = (ph + width) % 1.0
    b = 2 * p2 - 1 - _blep(p2, dt)
    return lp((a - b) * amp, 7000)


def lead_fm(notes, step_s, ratio=2.0, index=2.5, crush_last=False):
    """FM lead, carrier sine with a 2:1 modulator: the AI's voice."""
    total = sum(d for _, d, _ in notes) * step_s + 0.4
    n = int(total * SR)
    out = np.zeros(n)
    pos = 0.0
    prev = None
    count = sum(1 for nn, _, _ in notes if nn is not None)
    seen = 0
    for note, d, accent in notes:
        dur = d * step_s
        if note is not None:
            seen += 1
            m = midi(note)
            seg = int((dur + 0.12) * SR)
            t = np.arange(seg) / SR
            pitch = m + 0.2 * np.sin(2 * np.pi * 6 * t) * np.clip((t - 0.12) / 0.1, 0, 1)
            if prev is not None:
                pitch = pitch + (prev - m) * np.exp(-t / 0.01)
            last = crush_last and seen == count
            if last:
                pitch = pitch - np.clip((t - dur * 0.35) / 0.12, 0, 1)
            f = hz(pitch)
            ph = np.cumsum(f) / SR
            ix = index * (1.2 if accent else 1.0) * (0.6 + 0.4 * np.exp(-t / 0.15))
            x = np.sin(2 * np.pi * ph + ix * np.sin(2 * np.pi * ratio * ph))
            x *= env_adsr(seg, 0.004, 0.12, 0.75, 0.09, dur)
            if last:
                x = np.where(t > dur * 0.35, crush(x, 6, 8000), x)
            i0 = int(pos * SR)
            end = min(n, i0 + seg)
            out[i0:end] += x[:end - i0]
            prev = m
        pos += dur
    return out


def pad(notes, dur, vowel, voices=5, spread=12, attack=0.3, release=0.6):
    """Detuned saw stack through vowel formants: a dark sung pad."""
    n = int((dur + release) * SR)
    x = np.zeros((n, 2))
    for m in notes:
        for v in range(voices):
            cents = -spread + 2 * spread * v / max(1, voices - 1)
            s = saw(hz(m + cents / 100), n)
            a = (v / max(1, voices - 1) - 0.5) * 1.2
            x[:, 0] += s * np.cos((a + 1) * np.pi / 4)
            x[:, 1] += s * np.sin((a + 1) * np.pi / 4)
    x = formant(x, vowel) / (len(notes) * voices) * 6
    t = secs(n / SR)
    e = np.minimum(1, t / attack) * np.where(t < dur, 1.0, np.exp(-(t - dur) / release * 3))
    return x * e[:, None]


def chip(note, dur, width=0.125):
    n = int((dur + 0.01) * SR)
    x = pulse(hz(note), n, width) * np.exp(-secs(n / SR) / 0.09)
    return edge(x, 0.001, 0.006)


def bell(note, dur):
    n = int((dur + 1.2) * SR)
    t = secs(n / SR)
    f = hz(note)
    x = np.sin(2 * np.pi * f * t + 2.2 * np.exp(-t / 0.4) * np.sin(2 * np.pi * f * 3.51 * t))
    x += 0.35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / 0.5)
    return edge(x * np.exp(-t / 1.1), 0.001, 0.1)


# ---------------------------------------------------------------- mixing helpers

def reverb_ir(rt60, length, damp, seed):
    r = np.random.default_rng(seed)
    t = secs(length)
    ir = np.zeros((len(t), 2))
    for c in range(2):
        noise = r.standard_normal(len(t)) * np.exp(-6.91 * t / rt60)
        early = np.zeros(len(t))
        for k in range(9):
            i = int(r.uniform(0.006, 0.07) * SR)
            early[i] += r.uniform(0.2, 0.5) * (1 if r.random() > 0.5 else -1)
        ir[:, c] = lp(noise, damp) * 0.6 + early
    pre = int(0.018 * SR)
    ir = np.vstack([np.zeros((pre, 2)), ir])
    return ir / np.sqrt((ir ** 2).sum() / 2)


def convolve(x, ir):
    return np.stack([fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in range(2)], axis=1)


def sidechain(n, kicks, depth_db=-6.0, attack=0.005, release=0.12):
    g = np.ones(n)
    depth = 1 - db(depth_db)
    shape_t = secs(attack + release * 4)
    shape = np.where(shape_t < attack, shape_t / attack, np.exp(-(shape_t - attack) / release))
    for k in kicks:
        i = int(k * SR)
        end = min(n, i + len(shape))
        if i < n:
            g[i:end] = np.minimum(g[i:end], 1 - depth * shape[:end - i])
    return g


def fold(x, song):
    """Tails past the end ring on over the loop start, and the last 25 ms lean into the
    25 ms before the loop start, so the jump back has no seam."""
    body = x[:song.n].copy()
    tail = x[song.n:]
    room = min(len(tail), song.n - song.loop)
    body[song.loop:song.loop + room] += tail[:room]
    k = int(0.025 * SR)
    ramp = (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
    body[-k:] = body[-k:] * (1 - ramp) + body[song.loop - k:song.loop] * ramp
    return body


def k_weight(x):
    b1 = [1.53512485958697, -2.69169618940638, 1.19839281085285]
    a1 = [1.0, -1.69065929318241, 0.73248077421585]
    b2 = [1.0, -2.0, 1.0]
    a2 = [1.0, -1.99004745483398, 0.99007225036621]
    return lfilter(b2, a2, lfilter(b1, a1, x, axis=0), axis=0)


def lufs(x):
    y = k_weight(x)
    block, hop = int(0.4 * SR), int(0.1 * SR)
    z = np.array([np.mean(y[i:i + block] ** 2, axis=0).sum() for i in range(0, len(y) - block, hop)])
    loud = -0.691 + 10 * np.log10(z + 1e-12)
    z = z[loud > -70]
    rel = -0.691 + 10 * np.log10(z.mean() + 1e-12) - 10
    z = z[-0.691 + 10 * np.log10(z + 1e-12) > rel]
    return -0.691 + 10 * np.log10(z.mean() + 1e-12)


def true_peak(x):
    return 20 * np.log10(np.abs(resample_poly(x, 4, 1, axis=0)).max() + 1e-12)


def bands(x):
    m = x.mean(axis=1)
    spec = np.abs(np.fft.rfft(m[:SR * 40])) ** 2
    f = np.fft.rfftfreq(min(len(m), SR * 40), 1 / SR)
    edges = [20, 120, 500, 2000, 8000, 20000]
    e = [spec[(f >= lo) & (f < hi)].sum() for lo, hi in zip(edges, edges[1:])]
    return [round(float(100 * v / max(sum(e), 1e-12)), 1) for v in e]


def master(song, levels, sends, rt60, damp, target, chain=None, extra=None):
    """Sum tracks at their levels, add the room, glue, then set the loudness."""
    n = song.n + int(PAD * SR)
    dry = np.zeros((n, 2))
    wet = np.zeros((n, 2))
    sc = sidechain(n, song.kicks) if chain else None
    for name, buf in song.tracks.items():
        x = buf * db(levels.get(name, 0.0))
        if chain and name in chain:
            x = x * sc[:, None]
        dry += x
        wet += x * sends.get(name, 0.0)
    mix = dry + convolve(wet, reverb_ir(rt60, rt60 * 1.4, damp, 7))
    # Master tone: no sub rumble, a little less boom, presence and air for small speakers.
    mix = hp(mix, 32, 2)
    mix = peaking(mix, 70, -2.5, 0.8)
    mix = peaking(mix, 3200, 3.5, 0.6)
    mix = peaking(mix, 9000, 2.5, 0.7)
    if extra is not None:
        mix = extra(mix)
    mix = fold(mix, song)
    # Gentle glue: slow RMS compression, then a soft ceiling.
    env = np.sqrt(lfilter([0.002], [1, -0.998], (mix ** 2).mean(axis=1)) + 1e-9)
    thr = np.percentile(env, 70)
    gain = np.where(env > thr, (env / thr) ** (-0.25), 1.0)
    mix = mix * gain[:, None]
    mix = mix * db(target - lufs(mix))
    for _ in range(4):
        tp = true_peak(mix)
        if tp <= -1.0:
            break
        ceiling = db(-1.6)
        mix = np.tanh(mix / ceiling) * ceiling
        mix = mix * db(target - lufs(mix))
    return mix


def write(name, data):
    OUT.mkdir(parents=True, exist_ok=True)
    data = np.clip(data, -1, 1)
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setparams((2 if data.ndim == 2 else 1, 2, SR, 0, 'NONE', 'not compressed'))
        w.writeframes(np.rint(data * 32767).astype('<i2').tobytes())


def report(name, x, song=None):
    line = f'{name}: {len(x) / SR:.2f} s, {lufs(x):.1f} LUFS, true peak {true_peak(x):.1f} dBTP, bands {bands(x)}'
    if song is not None:
        seam = np.abs(x[-1] - x[song.loop]).max()
        line += f', loop_begin {song.loop} samples, seam step {seam:.3f}'
    print(line)


# ================================================================ phase 1: 야간 실기

P1_CHORDS = {
    'Dm': ('D', 'm'), 'Bb': ('Bb', 'M'), 'C': ('C', 'M'), 'Eb': ('Eb', 'M'), 'A': ('A', 'M'),
    'Gm': ('G', 'm'), 'Dm/F': ('D', 'm'), 'A7': ('A', 'M'),
}
P1_FORM = (['Dm', 'Dm', 'Eb', 'A']                                  # 1-4 intro
           + ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Dm', 'Eb', 'A'] * 2       # 5-20 A x2
           + ['Gm', 'Dm/F', 'Eb', 'Bb', 'Gm', 'Bb', 'Eb', 'A7']       # 21-28 B
           + ['Dm', 'Dm', 'Bb', 'C', 'Dm', 'Dm', 'Eb', 'A'] * 2       # 29-44 A' x2
           + ['Dm', 'Dm', 'Eb', 'Eb']                                 # 45-48 break
           + ['Dm', 'Eb', 'Dm', 'Eb', 'Bb', 'C', 'Bb', 'C', 'Gm', 'A', 'Gm', 'A']  # 49-60 build
           + ['Dm', 'Dm', 'Eb', 'A'])                                 # 61-64 turnaround

CHORD_TONES = {
    'Dm': ['D', 'F', 'A'], 'Bb': ['Bb', 'D', 'F'], 'C': ['C', 'E', 'G'], 'Eb': ['Eb', 'G', 'Bb'],
    'A': ['A', 'C#', 'E'], 'Gm': ['G', 'Bb', 'D'], 'Dm/F': ['F', 'A', 'D'], 'A7': ['A', 'C#', 'G'],
    'D': ['D', 'F#', 'A'], 'Cm': ['C', 'Eb', 'G'], 'Ao': ['A', 'C', 'Eb'],
}


def pc(name):
    return midi(name + '0') % 12


def low_root(chord, lo):
    """MIDI note of the chord root in [lo, lo + 11]."""
    root = CHORD_TONES[chord][0]
    if chord == 'Dm/F':
        root = 'F'
    p = pc(root)
    m = lo + ((p - lo) % 12)
    return m


def voicing(chord, octave_lo):
    out = []
    for name in CHORD_TONES[chord]:
        m = octave_lo + ((pc(name) - octave_lo) % 12)
        out.append(m)
    return sorted(out)


def notes(spec):
    """'A4:4 G4:4 -:4 C5:1!' -> [(name or None, sixteenths, accent)]."""
    out = []
    for tok in spec.split():
        name, d = tok.split(':')
        accent = d.endswith('!')
        out.append((None if name == '-' else name, float(d.rstrip('!')), accent))
    return out


P1_LEAD = [
    'A4:4! G4:4 F4:4 C4:4',
    'D4:8 -:4 F4:1 G4:1 A4:1 C5:1',
    'D5:6! C5:2 Bb4:4 A4:4',
    'G4:8 E4:4 C4:4',
    'F4:4! A4:4 G4:4 C4:4',
    'D4:8 -:4 A4:2 Bb4:2',
    'G4:4 Bb4:4 Eb5:8!',
    'C#5:8! A4:4 E4:4',
]
P1_LEAD_END = 'C#5:4! E5:4 A4:8'
P1_COUNTER = ['F3', 'A3', 'Bb3', 'E4', 'D4', 'F4', 'G4', 'A3']
RIFF_MINOR = [(0, 'm'), (0, 'm'), (0, 'm'), None, (3, 'o'), None, (0, 'm'), (0, 'm'),
              (1, 'o'), None, (0, 'm'), (0, 'm'), (-2, 'o'), None, (-5, 'm'), None]
RIFF_OPEN = [(0, 'm'), (0, 'm'), (0, 'm'), None, (0, 'o'), None, (0, 'm'), (0, 'm'),
             (0, 'o'), None, (0, 'm'), (0, 'm'), (-5, 'o'), None, (0, 'm'), None]


def phase1():
    s = Song(128, 64, 0.0, 5)
    st = s.step
    sections = {}
    for b in range(1, 65):
        sections[b] = ('intro' if b <= 4 else 'A' if b <= 20 else 'B' if b <= 28 else "A'" if b <= 44
                       else 'break' if b <= 48 else 'build' if b <= 60 else 'turn')
    for b in range(1, 65):
        chord = P1_FORM[b - 1]
        sec = sections[b]
        groot = low_root(chord, 33)           # riff root, A1..G#2
        broot = low_root(chord, 26)           # bass root, D1..C#2
        minor = P1_CHORDS[chord][1] == 'm' and chord != 'Dm/F'
        stop = b == 60
        # Guitars: drop-D riff, palm mutes and open power chords, double-tracked.
        if sec in ('intro', 'A', "A'", 'build', 'turn'):
            riff = RIFF_MINOR if minor else RIFF_OPEN
            for i, hit in enumerate(riff):
                if hit is None or (stop and i >= 12):
                    continue
                off, kind = hit
                length = 1 if kind == 'm' else 2
                for side, pan in ((0, -0.8), (1, 0.8)):
                    g = guitar(groot + off, length * st, kind == 'm', side=side)
                    s.put('gtr_mute' if kind == 'm' else 'gtr_open', s.at(b, i) + side * 0.008, g, 0.5, pan)
        elif sec == 'B':
            for side, pan in ((0, -0.8), (1, 0.8)):
                g = guitar(groot, 15 * st, False, side=side)
                s.put('gtr_open', s.at(b, 0) + side * 0.008, g, 0.42, pan)
        # Bass: eighth-note pedal on the root, octave jump on beat 4.
        if sec in ('B',):
            s.put('bass', s.at(b, 0), bass_saw(broot, 7.5 * st), 0.8)
            s.put('bass', s.at(b, 8), bass_saw(broot + (0 if chord != 'A7' else 7), 7.5 * st), 0.7)
        elif sec == 'break':
            s.put('bass', s.at(b, 0), bass_saw(26, 15.5 * st), 0.8)
        elif not (sec == 'intro' and b <= 2):
            for i in range(0, 16, 2):
                if stop and i >= 12:
                    continue
                note = broot + (12 if i == 12 else 0)
                s.put('bass', s.at(b, i), bass_saw(note, 1.8 * st), 0.85 if i % 4 == 0 else 0.7)
        # Typing at the teacher's keyboard: intro and the half-time B section.
        if sec in ('intro', 'B'):
            for i in range(16):
                if rng.random() < (0.8 if sec == 'intro' else 0.6):
                    s.put('keys', s.at(b, i) + rng.uniform(0, 0.03), click(), 0.5, rng.uniform(-0.3, 0.3))
        # Drums.
        drums(s, b, sec, stop)
        # Lead and harmony.
        if sec in ('A', "A'", 'turn'):
            k = (b - 5) % 8 if sec != 'turn' else 4 + (b - 61)
            line = P1_LEAD[k]
            if k == 7 and b in (20, 44):
                line = P1_LEAD_END
            s.put('lead', s.at(b, 0), lead_pulse(notes(line), st), 0.55, 0.05)
            if sec == "A'":
                s.put('counter', s.at(b, 0), pad([midi(P1_COUNTER[k])], 16 * st, VOWEL_O, 4, 10, 0.08, 0.3), 0.55)
                tones = voicing(chord, 74)
                for i in range(16):
                    s.put('chip', s.at(b, i), chip(tones[i % 3] + (12 if i % 6 == 5 else 0), st * 0.9), 0.32, 0.4 if i % 2 else -0.4)
        if sec in ('B', 'break', 'build'):
            v = voicing(chord, 57)
            s.put('pad', s.at(b, 0), pad(v + [v[0] - 12], 16 * st, VOWEL_O), 0.6)
        if sec == 'break' and b == 46:
            s.put('pad_lead', s.at(b, 0), pad([midi('A4')], 4 * st, VOWEL_O, 5, 8, 0.05, 0.2), 0.9)
            s.put('pad_lead', s.at(b, 4), pad([midi('G4')], 4 * st, VOWEL_O, 5, 8, 0.05, 0.2), 0.9)
            s.put('pad_lead', s.at(b, 8), pad([midi('F4')], 4 * st, VOWEL_O, 5, 8, 0.05, 0.2), 0.9)
            s.put('pad_lead', s.at(b, 12), pad([midi('C4')], 8 * st, VOWEL_O, 5, 8, 0.05, 0.6), 0.9)
        if sec == 'build':
            tones = voicing(chord, 62)
            for i in range(16):
                if stop and i >= 12:
                    continue
                s.put('chip', s.at(b, i), chip(tones[i % 3] + 12 * ((i // 3) % 2), st * 0.9), 0.28, 0.4 if i % 2 else -0.4)
            if b in (49, 53, 57):
                s.put('lead', s.at(b, 0), lead_pulse(notes('A4:4! G4:4 F4:4 C4:4' if b != 57 else 'A5:4! G5:4 F5:4 C5:4'), st), 0.5)
        if sec == 'intro' and b == 1:
            for i, nm in enumerate(['A4', 'G4', 'F4', 'C4']):
                s.put('bell', s.at(b, i * 4), bell(midi(nm), 4 * st), 0.35, -0.2)
            for i, nm in enumerate(['F4', 'A4', 'G4', 'C4']):
                s.put('bell', s.at(b + 1, i * 4), bell(midi(nm), 4 * st), 0.3, 0.2)
    # Guitar accents: slides into the A sections, the turnaround and the loop; squeals on
    # the half-time B, the build and the turnaround.
    for bar in (5, 29, 65):
        s.put('gtr_fx', s.at(bar) - 0.85, pick_slide(0.85), 0.5, -0.15)
    s.put('gtr_fx', s.at(60, 11.5), pick_slide(0.55), 0.5, 0.15)
    for bar, note in ((21, 'D6'), (49, 'A5'), (61, 'D6')):
        s.put('gtr_fx', s.at(bar), squeal(note, 1.3), 0.25, -0.25)
    levels = {'kick': -2, 'snare': -4, 'hat': -11, 'ride': -13, 'crash': -10, 'tom': -6, 'keys': -20,
              'gtr_mute': 3, 'gtr_open': 2, 'gtr_fx': -1, 'bass': -10, 'lead': -6, 'counter': -14, 'pad': -15,
              'pad_lead': -11, 'chip': -20, 'bell': -12}
    sends = {'snare': 0.25, 'lead': 0.3, 'counter': 0.4, 'pad': 0.45, 'pad_lead': 0.5, 'chip': 0.2,
             'bell': 0.5, 'gtr_open': 0.12, 'gtr_fx': 0.25, 'tom': 0.2, 'crash': 0.2, 'ride': 0.15, 'keys': 0.2}
    s.tracks['gtr_mute'] = cab(lp(s.tracks['gtr_mute'], 2600, 2))
    s.tracks['gtr_open'] = cab(s.tracks['gtr_open'])
    s.tracks['gtr_fx'] = cab(s.tracks['gtr_fx'], 8000)
    mix = master(s, levels, sends, 1.6, 5000, -16.0)
    return s, mix


def drums(s, b, sec, stop):
    st = s.step
    fill = b % 8 == 4 or b in (28, 64)
    if sec == 'intro' and b <= 2:
        return
    if sec == 'break':
        for i in (0, 8):
            s.put('kick', s.at(b, i), kick(150, 45, 0.02, 0.12), 0.9, human=False)
            s.kicks.append(s.at(b, i))
        return
    if sec == 'B':
        for i in (0, 10):
            s.put('kick', s.at(b, i), kick(150, 45, 0.02, 0.12), 0.9, human=False)
            s.kicks.append(s.at(b, i))
        s.put('snare', s.at(b, 8), snare(), 0.9)
        for i in range(0, 16, 4):
            s.put('ride', s.at(b, i), ride(), 0.7 if i == 0 else 0.5, 0.3)
        if b == 28:
            for k, f in enumerate((180, 150, 120, 95)):
                s.put('tom', s.at(b, 12 + k), tom(f), 0.7, -0.5 + k * 0.33)
        return
    kicks = [0, 3, 6, 10]
    if b % 2 == 0:
        kicks = [0, 3, 6, 10, 11]
    for i in kicks:
        if stop and i >= 12:
            continue
        s.put('kick', s.at(b, i), kick(150, 45, 0.02, 0.12), 0.95 if i % 4 == 0 else 0.8, human=False)
        s.kicks.append(s.at(b, i))
    if sec == 'build':
        # Snare roll that tightens: quarters, eighths, then sixteenths, rising in level.
        rate = 4 if b < 53 else 2 if b < 57 else 1
        for i in range(0, 16, rate):
            if stop and i >= 12:
                continue
            g = 0.25 + 0.6 * ((b - 49) * 16 + i) / (12 * 16)
            s.put('snare', s.at(b, i), snare(200, 0.07, False), g)
    else:
        for i in (4, 12):
            if fill and i == 12:
                continue
            s.put('snare', s.at(b, i), snare(), 0.9)
        if not fill:
            s.put('snare', s.at(b, 15), snare(210, 0.05, False), db(-12))
    if sec != 'build':
        for i in range(0, 16, 2):
            if fill and i >= 12:
                continue
            s.put('hat', s.at(b, i), hat(i == 14), 0.75 if i % 4 == 0 else 0.55, -0.35)
    if fill and sec != 'build':
        pattern = [(12, 'snare'), (13, 'snare'), (14, 'tom1'), (15, 'tom2')] if b % 16 == 12 else \
                  [(12, 'tom1'), (13, 'tom1'), (14, 'tom2'), (15, 'snare')]
        for i, kind in pattern:
            if kind == 'snare':
                s.put('snare', s.at(b, i), snare(205, 0.08, False), 0.75)
            else:
                s.put('tom', s.at(b, i), tom(160 if kind == 'tom1' else 115), 0.8, -0.4 if kind == 'tom1' else 0.4)
    if (b - 5) % 4 == 0 and sec in ("A'", 'turn', 'A') or b in (5, 29, 49, 61):
        s.put('crash', s.at(b, 0), crash(), 0.8, 0.3 if b % 8 else -0.3)


# ================================================================ phase 2: SYSTEM OVERRIDE

P2_FORM = (['D', 'Eb', 'Cm', 'D', 'D', 'Eb', 'Gm', 'Eb']       # 1-8 drop A
           + ['D', 'Eb', 'Cm', 'D', 'D', 'Eb', 'Gm', 'Eb']     # 9-16 A2
           + ['Gm', 'Eb', 'Cm', 'D', 'Gm', 'Eb', 'Ao', 'D']    # 17-24 B
           + ['D', 'Eb', 'D', 'Eb']                            # 25-28 break
           + ['Cm', 'Gm', 'Eb', 'Eb']                          # 29-32 build
           + ['D', 'Eb', 'D', 'Eb', 'Cm', 'Gm', 'Eb', 'D'] * 2)  # 33-48 climax

P2_LEAD = [
    'A4:4! G4:4 F#4:4 Eb4:4',
    'G4:6 Bb4:2 Eb5:8!',
    'C5:4! Bb4:2 G4:2 Eb4:8',
    'F#4:4 A4:4 D5:8!',
    'F#4:4! A4:4 G4:4 Eb4:4',
    'Eb5:4! D5:2 C5:2 Bb4:8',
    'D5:6! Bb4:2 G4:4 A4:4',
    'Bb4:4 G4:4 Eb4:4 D4:4',
]
P2_CLIMAX = [
    'A5:4! G5:4 F#5:4 Eb5:4',
    'G5:8! Bb5:8',
    'A5:4! F#5:4 D5:8',
    'Eb5:4 G5:4 Bb5:8!',
    'C6:6! Bb5:2 G5:8',
    'D6:4! Bb5:4 G5:4 A5:4',
    'Bb5:4 G5:4 Eb5:8!',
    'F#5:4 A5:4 D6:8!',
]
P2_SIREN = ['D5', 'G5', 'Eb5', 'F#5', 'D5', 'Bb5', 'C6', 'A5']
M2_PRIME = 'F#4:4! A4:4 G4:4 Eb4:4'


def siren(note, dur):
    n = int((dur + 0.1) * SR)
    t = secs(n / SR)
    wob = np.sign(np.sin(2 * np.pi * 4 * t))
    f = hz(midi(note) + 0.5 + 0.5 * wob)
    f = lp(f, 60, 1)
    x = pulse(f, n, 0.5) * env_adsr(n, 0.02, 0.2, 0.8, 0.1, dur)
    return lp(x, 5000)


def phase2():
    head = 3.44
    s = Song(150, 48, head, 9)
    layer = Song(150, 48, head, 9)
    st = s.step
    stinger(s)
    for b in range(1, 49):
        chord = P2_FORM[b - 1]
        sec = ('drop' if b <= 8 else 'A2' if b <= 16 else 'B' if b <= 24 else 'break' if b <= 28
               else 'build' if b <= 32 else 'climax')
        groot = low_root(chord, 33)
        broot = low_root(chord, 26)
        # Gallop: an eighth and two sixteenths on every beat.
        if sec in ('drop', 'A2', 'B', 'climax', 'build'):
            for beat in range(4):
                for k, (off, ln) in enumerate(((0, 2), (2, 1), (3, 1))):
                    i = beat * 4 + off
                    s.put('bass', s.at(b, i), bass_fm(broot + (12 if beat == 3 and k == 0 else 0), ln * st * 0.9), 0.85)
                    if sec != 'build' or b >= 31:
                        for side, pan in ((0, -0.8), (1, 0.8)):
                            g = guitar(groot, ln * st, True, drive=12, side=side)
                            s.put('gtr', s.at(b, i) + side * 0.007, g, 0.45, pan)
        elif sec == 'break':
            s.put('bass', s.at(b, 0), bass_fm(broot, 15 * st), 0.8)
        drums2(s, layer, b, sec)
        # Choir pad from A2 on.
        if sec in ('A2', 'B', 'break', 'build', 'climax'):
            v = voicing(chord, 57)
            s.put('choir', s.at(b, 0), pad(v + [v[0] + 12, v[0] - 12], 16 * st, VOWEL_A, 7, 15, 0.25, 0.5), 0.7)
        if sec in ('A2', 'climax'):
            tones = voicing(chord, 74)
            for i in range(16):
                s.put('arp', s.at(b, i), chip(tones[(i * 2) % 3] + (12 if i % 4 == 3 else 0), st * 0.8, 0.25), 0.3, 0.45 if i % 2 else -0.45)
        if sec in ('drop', 'A2'):
            k = (b - 1) % 8
            line = notes(P2_LEAD[k])
            x = lead_fm(line, st, crush_last=k in (0, 4))
            s.put('lead', s.at(b, 0), x, 0.55)
        elif sec == 'climax':
            k = (b - 33) % 8
            line = notes(P2_CLIMAX[k])
            x = lead_fm(line, st, crush_last=k == 0)
            s.put('lead', s.at(b, 0), x, 0.5)
            layer.put('lead_oct', layer.at(b, 0), lead_fm([(n_[:-1] + str(int(n_[-1]) - 1) if n_ else None, d, a) for n_, d, a in line], st, 3.0, 1.6), 0.5)
            if k % 2 == 0:
                s.put('counter', s.at(b, 0), lead_fm(notes(M2_PRIME), st, 1.0, 1.2), 0.45, -0.25)
        elif sec == 'B':
            k = b - 17
            s.put('siren', s.at(b, 0), siren(P2_SIREN[k], 15.5 * st), 0.5, 0.15)
        elif sec == 'break':
            # Beat repeat: the last sixteenth of beat three stutters three times.
            v = voicing(chord, 62)
            for r in range(3):
                s.put('stab', s.at(b, 12 + r), pad(v, st * 0.7, VOWEL_A, 5, 12, 0.004, 0.03), 0.8)
        if sec == 'drop' and b in (1,):
            s.put('crash', s.at(1, 0), crash(1.2), 1.0)
    # Guitar accents: a squeal on the drop, the B section and the climax; slides into the
    # loop start (both ways in), and into the climax.
    for bar in (9, 33, 49):
        s.put('gtr_fx', s.at(bar) - 0.8, pick_slide(0.8), 0.5, 0.15)
    for bar, note in ((1, 'D6'), (17, 'Bb5'), (33, 'A5')):
        s.put('gtr_fx', s.at(bar) + 0.02, squeal(note, 1.2), 0.25, -0.25)
    levels = {'kick': -1, 'snare': -5, 'clap': -9, 'hat': -12, 'crash': -9, 'tom': -6, 'bass': -9,
              'gtr': 0, 'gtr_fx': -1, 'lead': -5, 'counter': -13, 'choir': -12, 'arp': -19, 'siren': -12,
              'stab': -10, 'riser': -14, 'fx': -3}
    sends = {'snare': 0.25, 'clap': 0.3, 'lead': 0.35, 'counter': 0.4, 'choir': 0.5, 'arp': 0.3, 'gtr_fx': 0.25,
             'siren': 0.4, 'stab': 0.5, 'crash': 0.2, 'fx': 0.35}
    s.tracks['gtr'] = cab(s.tracks['gtr'], 7000)
    s.tracks['gtr_fx'] = cab(s.tracks['gtr_fx'], 8000)

    def build_filter(mix):
        a, z = int(s.at(29) * SR), int(s.at(33) * SR)
        cut = 800 * (20000 / 800) ** (np.linspace(0, 1, z - a) ** 2)
        keep = mix.copy()
        keep[a:z] = tv_lp(mix[a:z], cut)
        return keep

    mix = master(s, levels, sends, 2.2, 6500, -15.0, chain={'bass', 'choir', 'gtr'}, extra=build_filter)
    lay = layer_mix(layer, s, levels)
    return s, mix, lay


def layer_mix(layer, s, levels):
    n = layer.n + int(PAD * SR)
    x = np.zeros((n, 2))
    for name, buf in layer.tracks.items():
        x += buf * db({'hat32': -16, 'lead_oct': -12}.get(name, -12))
    x = fold(x, layer)
    return x * db(-15.0 - 3.0 - lufs(x))


def drums2(s, layer, b, sec):
    st = s.step
    if sec == 'break':
        for i in (0, 3):
            s.put('kick', s.at(b, i), kick(140, 42, 0.02, 0.15), 0.9 if i == 0 else 0.7, human=False)
            s.kicks.append(s.at(b, i))
        return
    kicks = [0, 4, 8, 12, 14] if sec != 'B' else list(range(0, 16, 2))
    for i in kicks:
        s.put('kick', s.at(b, i), kick(170, 42, 0.015, 0.1, punch=0.5), 1.0 if i % 4 == 0 else 0.8, human=False)
        s.kicks.append(s.at(b, i))
    if sec == 'build':
        rate = {29: 2, 30: 1, 31: 0.5, 32: 0.5}[b]
        i = 0.0
        while i < 16:
            g = 0.35 + 0.55 * ((b - 29) * 16 + i) / 64
            s.put('snare', s.at(b, i), snare(210, 0.05, False), g)
            i += rate
        n = int(s.bar * SR)
        if b == 29:
            t = secs(4 * s.bar)
            noise = rng.standard_normal(len(t))
            cut = 200 * (8000 / 200) ** (t / t[-1])
            r = tv_lp(hp(noise, 150), cut) * (t / t[-1]) ** 1.5
            s.put('riser', s.at(29, 0), r, 1.0, human=False)
        return
    for i in (4, 12):
        s.put('snare', s.at(b, i), snare(200, 0.08), 0.9)
        s.put('clap', s.at(b, i), clap(), 0.8, 0.1)
    if sec == 'B':
        for i in (7, 15):
            s.put('snare', s.at(b, i), snare(220, 0.05, False), 0.45)
        if b == 24:
            for i in range(8, 16):
                s.put('snare', s.at(b, i), snare(215, 0.05, False), 0.5 + 0.05 * (i - 8))
    for i in range(16):
        h = hat(False, 0.5, 6, 16000)
        s.put('hat', s.at(b, i), h, 0.8 if i % 4 == 0 else 0.45, 0.35)
    for i in range(32):
        layer.put('hat32', layer.at(b, i / 2), hat(False, 0.5, 6, 16000), 0.7 if i % 8 == 0 else 0.4, -0.35)
    if sec == 'climax' and (b - 33) % 4 == 0:
        s.put('crash', s.at(b, 0), crash(1.3), 0.9, 0.3 if b % 8 else -0.3)
    if b % 8 == 0 and sec != 'B':
        for k, f in enumerate((200, 160, 125, 100)):
            s.put('tom', s.at(b, 12 + k), tom(f), 0.75, -0.5 + k * 0.33)


def stinger(s):
    """Transition 0.50 s .. 3.94 s, baked in front of bar 1 (file time = transition - 0.50)."""
    hold = 2.02
    t = secs(hold)
    drone = 0.7 * np.sin(2 * np.pi * hz(26) * t) + 0.5 * tri(hz(38), len(t))
    drone *= np.minimum(1, t / 0.4)
    hum = db(-6) * (np.sin(2 * np.pi * 120 * t) + 0.6 * np.sin(2 * np.pi * 180 * t)) * np.minimum(1, t / 0.2)
    s.put('fx', 0.0, (drone + hum) * db(-14), 1.0, human=False)
    s.put('fx', 0.2, pad([38, 45, 50], 1.7, VOWEL_O, 5, 10, 0.8, 0.3) * db(-6), 1.0, human=False)
    # Gather: rising noise, a reversed crash and a three-voice saw glide D3 -> D5.
    rise = 1.28
    t = secs(rise)
    u = t / t[-1]
    noise = rng.standard_normal(len(t))
    # Noise brightening as it rises: a low-pass opening 300 Hz -> 12 kHz.
    shaped = tv_lp(hp(noise, 200), 300 * (12000 / 300) ** u) * u ** 1.2
    s.put('fx', 2.02, shaped * db(-10), 1.0, human=False)
    rc = crash(1.2)[::-1][-len(t):]
    s.put('fx', 2.02 + rise - len(rc) / SR, rc * db(-8), 1.0, human=False)
    glide = np.zeros(len(t))
    for cents in (-8, 0, 8):
        glide += saw(hz(50 + 24 * u ** 1.6 + cents / 100), len(t))
    glide = lp(glide, 4000) * db(-24 + 14 * u) / 3
    s.put('fx', 2.02, glide, 2.4, human=False)
    for tt in (2.60, 3.00, 3.30, 3.50, 3.62, 3.72):
        s.put('fx', tt - 0.50, kick(120, 40, 0.02, 0.18), 0.55 + 0.08 * (tt - 2.6) / 0.28, human=False)
    # 3.80 .. 3.94: silence. 3.94: the drop with a boom and a crash.
    t = secs(1.0)
    f = 28 + 27 * np.exp(-t / 0.25)
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.45)
    s.put('fx', s.head, np.tanh(1.5 * boom) * db(0), 1.0, human=False)
    s.put('crash', s.head, crash(1.2), 1.0, human=False)


# ================================================================ cues

def power_down():
    t = secs(0.3)
    f = 30 + 50 * np.exp(-t / 0.08)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)
    x += 0.2 * lp(rng.standard_normal(len(t)), 400) * np.exp(-t / 0.05)
    return edge(np.tanh(1.4 * x), 0.001, 0.04) * db(-3)


if __name__ == '__main__':
    s1, m1 = phase1()
    write('night_exam', m1)
    report('night_exam', m1, s1)
    s2, m2, lay = phase2()
    write('system_override', m2)
    report('system_override', m2, s2)
    write('override_final', lay)
    report('override_final', lay, s2)
    both = m2 + lay
    print(f'override + final layer: true peak {true_peak(both):.1f} dBTP')
    write('power_down', power_down())
    print('drop at', s2.head, 's into system_override; bar 33 at', round(s2.at(33), 4), 's; phase 1 bar 49 at', round(s1.at(49), 4), 's')
