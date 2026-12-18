"""Render the original Night Lab score and optional Audacity stems."""
from pathlib import Path
import argparse
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 48000
BEAT = 22500  # 128 BPM
BARS = 24
LENGTH = BARS * 4 * BEAT
TAU = 2 * np.pi
rng = np.random.default_rng(88)
tracks = {name: np.zeros((LENGTH, 2), dtype=np.float32)
          for name in ("rhythm", "bass", "keys", "lead")}


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def envelope(t, attack, release):
    return np.minimum(1, t / attack) * np.minimum(1, (t[-1] - t) / release)


def place(track, beat, samples, gain, pan=0):
    start = round(beat * BEAT) % LENGTH
    angle = (pan + 1) * np.pi / 4
    stereo = (gain * samples)[:, None] * np.array([np.cos(angle), np.sin(angle)])
    head = min(len(stereo), LENGTH - start)
    tracks[track][start:start + head] += stereo[:head]
    tracks[track][:len(stereo) - head] += stereo[head:]


def drum(kind):
    if kind == "kick":
        t = time(.28)
        phase = TAU * (49 * t + 3.1 * (1 - np.exp(-40 * t)))
        sound = np.sin(phase) * np.exp(-15 * t) + .10 * rng.uniform(-1, 1, len(t)) * np.exp(-140 * t)
    elif kind == "snare":
        t = time(.20)
        noise = rng.uniform(-1, 1, len(t))
        sound = .66 * (noise - np.roll(noise, 1) * .75) * np.exp(-26 * t)
        sound += .35 * np.sin(TAU * (183 * t + .6 * (1 - np.exp(-30 * t)))) * np.exp(-33 * t)
    else:
        t = time(.11 if kind == "open" else .055)
        noise = rng.uniform(-1, 1, len(t))
        sound = .48 * (noise - np.roll(noise, 1)) * np.exp(-(35 if kind == "open" else 75) * t)
    return sound * envelope(t, .002, .012)


def bass_note(note, beats):
    t = time(beats * BEAT / RATE)
    phase = TAU * hz(note) * t
    sound = (.70 * np.sin(phase) + .22 * np.sin(phase * 2) +
             .10 * np.sin(phase * 3) * np.exp(-8 * t))
    return sound * envelope(t, .008, .032) * np.exp(-1.6 * t)


def key_note(note, seconds, soft=False):
    t = time(seconds)
    phase = TAU * hz(note) * t
    sound = (.74 * np.sin(phase) +
             .19 * np.sin(phase * 2.005) * np.exp(-3 * t) +
             .10 * np.sin(phase * 3.01) * np.exp(-7 * t))
    return sound * envelope(t, .11 if soft else .009, .21 if soft else .075) * np.exp((-1.0 if soft else -3.8) * t)


def lead_note(note, seconds):
    t = time(seconds)
    phase = TAU * hz(note) * t + .20 * np.sin(TAU * 5.3 * t) * np.minimum(1, t * 6)
    sound = .76 * np.sin(phase) + .19 * np.sin(phase * 2.001) + .08 * np.sin(phase * 3.004)
    return sound * envelope(t, .018, .082) * np.exp(-2.8 * t)


# D minor, Bb, G minor, A. The last eight bars introduce the upper melody.
chords = [
    (38, (62, 65, 69, 72)),
    (34, (58, 62, 65, 69)),
    (31, (58, 62, 67, 69)),
    (33, (57, 61, 64, 67)),
]
melodies = [
    [(0, 74, .48), (.75, 77, .22), (1.25, 81, .56), (2.75, 77, .21), (3.25, 76, .36)],
    [(0, 74, .52), (1.5, 72, .32), (2.25, 69, .72), (3.25, 65, .28)],
    [(0, 67, .32), (.75, 70, .28), (1.25, 74, .58), (2.75, 77, .30), (3.25, 74, .29)],
    [(0, 73, .55), (1.5, 76, .37), (2.25, 79, .35), (3.0, 73, .38)],
]
arp_order = (0, 2, 1, 3, 2, 0, 3, 1)

for bar in range(BARS):
    start = bar * 4
    root, chord = chords[bar % 4]
    for offset in ([0, 2.5] if bar < 4 else [0, 1.75, 2.5]):
        place("rhythm", start + offset, drum("kick"), .48)
    if bar >= 4:
        for offset in (1, 3):
            place("rhythm", start + offset, drum("snare"), .22, .05)
    for step in range(8):
        offset = step / 2 + (.045 if step % 2 else 0)
        kind = "open" if step == 7 and bar % 2 == 1 else "hat"
        place("rhythm", start + offset, drum(kind), .08 if step % 2 else .043, (-1 if step % 2 else 1) * .21)
    if bar in (7, 15, 23):
        for offset in (3.25, 3.5, 3.75):
            place("rhythm", start + offset, drum("snare"), .09 + (offset - 3) * .07, -.15)
    for offset, note, length in ((0, root, .7), (1, root+12, .29), (1.75, root, .4),
                                 (2.5, root+7, .41), (3.25, root+12, .38)):
        place("bass", start + offset, bass_note(note, length), .25 if bar >= 4 else .19)
    for j, note in enumerate(chord):
        place("keys", start, key_note(note, 2.1, soft=True), .065, (-.55, .40, -.28, .64)[j])
    for step, j in enumerate(arp_order):
        offset = step / 2 + (.045 if step % 2 else 0)
        place("keys", start + offset, key_note(chord[j] + 12, .29),
              .105 if step in (0, 3, 6) else .055, (-1 if step % 2 else 1) * .47)
    if bar >= 16 or 8 <= bar < 12:
        for offset, note, length in melodies[bar % 4]:
            sound = lead_note(note, length)
            place("lead", start + offset, sound, .14, -.08)
            place("lead", start + offset + .375, sound, .032, .72)
            place("lead", start + offset + .75, sound, .019, -.62)


def write_wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    data = np.rint(np.clip(samples, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(data.tobytes())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stems", type=Path, help="also write four aligned WAVs for Audacity")
    args = parser.parse_args()
    mix = sum(tracks.values())
    gain = .68 / np.max(np.abs(mix))
    write_wav(ROOT / "assets/audio/night_lab_bgm.wav", mix * gain)
    if args.stems:
        for name, samples in tracks.items():
            write_wav(args.stems / f"night_lab_{name}.wav", samples * gain)
