"""Synthesize the FestivalBoss ending score and cues without external samples.

Requires NumPy and SciPy, as does make_boss_music.py.

    python tools/make_ending_audio.py
    python tools/make_ending_audio.py --output-dir build/ending-audio

The script preserves existing files unless --replace is supplied.
"""

import argparse
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt


RATE = 44_100
PEAK = int(np.floor(32768 * 10 ** (-3 / 20)))
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SEED = 221218


def clock(duration):
    return np.arange(round(duration * RATE)) / RATE


def wave_at(frequency, time, phase=0):
    return np.sin(2 * np.pi * frequency * time + phase)


def ramp(time, attack):
    return np.sin(np.pi / 2 * np.clip(time / attack, 0, 1)) ** 2


def fade_out(time, duration, length):
    return ramp(duration - 1 / RATE - time, length)


def band_noise(rng, count, low, high):
    sos = butter(2, (low, high), "bandpass", fs=RATE, output="sos")
    return sosfilt(sos, rng.standard_normal(count))


def put(mix, position, signal, gain=1.0, pan=0.0):
    start = round(position * RATE)
    count = min(len(signal), len(mix) - start)
    angle = (pan + 1) * np.pi / 4
    mix[start:start + count] += (
        gain * signal[:count, None] * np.array([np.cos(angle), np.sin(angle)])
    )


def piano(note, duration, hardness, rng):
    time = clock(duration)
    frequency = 440 * 2 ** ((note - 69) / 12)
    signal = np.zeros_like(time)
    partials = ((1, 1, 1.35), (2, 0.28, 0.66), (3, 0.14, 0.42),
                (4, 0.075, 0.32), (5, 0.029, 0.19), (7, 0.014, 0.10))
    for partial, gain, decay in partials:
        # Slight string stiffness and a quieter, detuned second string.
        pitch = frequency * partial * np.sqrt(1 + 0.00025 * partial ** 2)
        phase = rng.uniform(-0.3, 0.3)
        string = wave_at(pitch, time, phase)
        string += 0.23 * wave_at(pitch * 1.0009, time, phase + 0.37)
        level = gain if partial == 1 else gain * hardness
        signal += level * string * np.exp(-time / decay)
    hammer = band_noise(rng, len(time), 1200, 4900) * np.exp(-time / 0.012)
    return (signal + 0.055 * hardness * hammer) * ramp(time, 0.009) * fade_out(
        time, duration, 0.25
    )


def music_box(note):
    time = clock(1.6)
    frequency = 440 * 2 ** ((note - 69) / 12)
    tine = wave_at(frequency, time) * np.exp(-time / 0.38)
    tine += 0.18 * wave_at(frequency * 2.76, time) * np.exp(-time / 0.14)
    tine += 0.07 * wave_at(frequency * 5.41, time) * np.exp(-time / 0.064)
    return tine * ramp(time, 0.007) * fade_out(time, 1.6, 0.20)


def pad(note, duration, detune, phase):
    time = clock(duration)
    frequency = 440 * 2 ** ((note - 69) / 12)
    tone = 0.65 * wave_at(frequency * detune, time, phase)
    tone += 0.22 * wave_at(frequency / detune * 2, time, phase / 2)
    tone *= 0.9 + 0.1 * wave_at(0.35, time, phase)
    return tone * ramp(time, 1.1) * fade_out(time, duration, 1.5)


def ending_theme():
    rng = np.random.default_rng(SEED)
    duration = 24.0
    time = clock(duration)
    music = np.zeros((len(time), 2))

    # The first four phrases of P1_LEAD in make_boss_music.py, with rubato.
    # MIDI 69/67/65/60 is the familiar A–G–F–C opening.
    melody = (
        (0.62, 69, 0.24), (1.61, 67, 0.21), (2.61, 65, 0.23), (3.58, 60, 0.20),
        (4.64, 62, 0.28), (7.47, 65, 0.22), (7.69, 67, 0.24), (7.93, 69, 0.29),
        (8.18, 72, 0.31), (8.91, 74, 0.50), (10.39, 72, 0.34),
        (10.91, 70, 0.41), (11.92, 69, 0.36),
        (13.04, 67, 0.36), (15.12, 64, 0.30), (16.11, 60, 0.25),
        (17.12, 65, 0.29), (17.97, 64, 0.24), (19.05, 62, 0.30),
        (20.69, 69, 0.16), (21.45, 74, 0.14),
    )
    for start, note, velocity in melody:
        pan = np.clip((note - 66) * 0.023, -0.28, 0.28)
        put(music, start, piano(note, 3.4, 0.66 + velocity * 0.6, rng), velocity, pan)
        if 8.85 <= start <= 13.1 or start == 21.45:
            put(music, start + 0.037, music_box(note + 12), velocity * 0.17, -pan / 2)

    chords = (
        (0.18, (38, 45, 53, 60), 0.11), (4.62, (34, 41, 50, 57), 0.12),
        (8.89, (41, 48, 57, 64), 0.20), (12.97, (36, 43, 52, 57), 0.15),
        (16.91, (38, 45, 53, 64), 0.13), (20.64, (38, 45, 57, 65), 0.08),
    )
    for start, notes, level in chords:
        for index, note in enumerate(notes):
            spread = (-0.24, -0.12, 0.16, 0.27)[index]
            onset = start + (0, 0.13, 0.36, 0.79)[index]
            put(music, onset, piano(note, 4.1, 0.48, rng), level, spread)
            length = min(4.75, duration - start)
            put(music, start, pad(note + 12, length, 1.0015, rng.uniform(0, 6)),
                level * 0.21, -spread * 1.9)

    # Short diffuse room reflections. The dry piano remains centered and distinct.
    dry = music.copy()
    for milliseconds, amount in ((37, 0.12), (71, 0.09), (133, 0.055), (229, 0.038)):
        delay = round(milliseconds * RATE / 1000)
        music[delay:] += amount * dry[:-delay, ::-1]

    opening = np.interp(time, (0, 0.8, 3.0, 5.1, 8.85, 9.22), (0, 0.17, 0.19, 0.54, 0.68, 1))
    return music * (opening * fade_out(time, duration, 4.0))[:, None]


def finisher_cut():
    rng = np.random.default_rng(SEED + 1)
    duration = 0.90
    time = clock(duration)
    mix = np.zeros((len(time), 2))
    snap = band_noise(rng, len(time), 2400, 10400) * np.exp(-time / 0.013)
    air = band_noise(rng, len(time), 880, 3600) * np.exp(-time / 0.052)
    put(mix, 0, (0.88 * snap + 0.31 * air) * ramp(time, 0.0014))

    # One strike, with an inharmonic steel ring rather than a bass impact.
    for frequency, decay, gain, pan in (
        (784, 0.28, 0.24, -0.15), (1181, 0.23, 0.19, 0.2),
        (1849, 0.17, 0.13, -0.38), (2773, 0.11, 0.08, 0.35),
        (4181, 0.063, 0.043, 0.08),
    ):
        phase = 2 * np.pi * (frequency * time + 0.8 * (1 - np.exp(-time / 0.019)))
        ring = np.sin(phase) * np.exp(-time / decay) * ramp(time, 0.005)
        put(mix, 0.004, ring, gain, pan)
    return mix * fade_out(time, duration, 0.16)[:, None]


def domain_shatter():
    rng = np.random.default_rng(SEED + 2)
    duration = 2.20
    time = clock(duration)
    mix = np.zeros((len(time), 2))
    pitch = 43 + 67 * np.exp(-time / 0.057)
    thump = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-time / 0.175)
    body = band_noise(rng, len(time), 110, 680) * np.exp(-time / 0.105)
    put(mix, 0, (0.78 * thump + 0.30 * body) * ramp(time, 0.005))
    crack = band_noise(rng, len(time), 1350, 10800) * np.exp(-time / 0.042)
    put(mix, 0.012, crack * ramp(time, 0.002), 0.54)

    # Dense fragments up front, a few light pieces falling after the impact.
    onsets = np.r_[rng.uniform(0.030, 0.27, 17), rng.uniform(0.27, 0.85, 12),
                   (0.94, 1.08, 1.22, 1.43, 1.68)]
    fragment_time = clock(0.41)
    for start in np.sort(onsets):
        pitch = rng.uniform(970, 4150) + 320 * start
        decay = rng.uniform(0.028, 0.104)
        pan = rng.uniform(-0.86, 0.86)
        fracture = wave_at(pitch, fragment_time)
        fracture += 0.47 * wave_at(pitch * 1.54, fragment_time)
        fracture += 0.22 * wave_at(pitch * 2.03, fragment_time)
        fracture *= np.exp(-fragment_time / decay)
        fracture *= ramp(fragment_time, 0.0024) * fade_out(fragment_time, 0.41, 0.058)
        put(mix, start, fracture, rng.uniform(0.045, 0.13) * np.exp(-start / 0.73), pan)

    data_time = clock(0.091)
    for start, pitch, pan in ((0.37, 1520, -0.7), (0.58, 2140, 0.68), (0.80, 1790, -0.49)):
        flutter = 0.56 + 0.44 * wave_at(41, data_time)
        spark = wave_at(pitch, data_time) * flutter * np.exp(-data_time / 0.023)
        put(mix, start, spark * ramp(data_time, 0.002) * fade_out(data_time, 0.091, 0.014),
            0.06, pan)

    dry = mix.copy()
    for milliseconds, amount in ((82, 0.11), (146, 0.065), (297, 0.038)):
        delay = round(milliseconds * RATE / 1000)
        mix[delay:] += amount * dry[:-delay, ::-1]
    return mix * fade_out(time, duration, 0.25)[:, None]


def write_wav(path, signal, replace):
    # Floor the target in PCM units so rounding cannot overshoot the -3 dBFS ceiling.
    peak = np.max(np.abs(signal))
    pcm = np.rint(signal * (PEAK / peak)).astype("<i2")
    with path.open("wb" if replace else "xb") as destination:
        with wave.open(destination, "wb") as wav:
            wav.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            wav.writeframes(pcm.tobytes())
    measured = np.max(np.abs(pcm.astype(np.int32))) / 32768
    print(f"{path.name}  {len(pcm) / RATE:.2f} s  {20 * np.log10(measured):.4f} dBFS")


def main():
    sounds = {
        "ending_theme": ending_theme,
        "finisher_cut": finisher_cut,
        "domain_shatter": domain_shatter,
    }
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=OUTPUT)
    parser.add_argument("--only", choices=sounds, action="append")
    parser.add_argument("--replace", action="store_true", help="Replace existing WAVs explicitly.")
    args = parser.parse_args()
    args.output_dir.mkdir(parents=True, exist_ok=True)
    for name in args.only or sounds:
        path = args.output_dir / f"{name}.wav"
        if path.exists() and not args.replace:
            print(f"{path.name}  preserved existing file")
            continue
        write_wav(path, sounds[name](), args.replace)


if __name__ == "__main__":
    main()
