"""Original reprise for the AI room. Shares the first score's tempo and downbeat."""
from pathlib import Path
import numpy as np

import make_night_lab_music as band

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio'

# Each phrase is scored in sixteenths. The lower, open answer leaves room for the cut.
MELODY = [
    '0:B4:2 2:E5:3 6:D5:2 8:B4:3 12:G4:2 14:B4:2',
    '0:C5:5 6:G4:1 7:E4:4 12:B4:3',
    '0:A4:2 3:C5:3 6:B4:1 7:A4:5 13:E5:2',
    '0:D#5:4 5:B4:3 9:F#4:5',
    '0:B4:2 2:E5:3 6:G5:2 8:F#5:3 12:E5:2 14:D5:1',
    '0:B4:4 6:D5:2 8:G5:5 14:D5:2',
    '0:E5:4 5:D5:2 7:C5:3 11:G4:3',
    '0:A4:2 3:B4:3 7:F#4:3 10:B4:2 12:D#5:3',
    '0:G5:5 6:E5:3 10:D5:2 12:C5:2',
    '0:A4:2 2:D5:2 4:F#5:3 8:E5:3 12:D5:3',
    '0:F#5:4 6:D5:2 8:B4:3 12:A4:2 14:B4:1',
    '0:G4:3 4:B4:2 6:E5:7',
    '0:E5:3 4:G5:2 6:A5:3 11:G5:2 14:E5:2',
    '0:D5:4 6:F#5:1 7:A5:3 12:F#5:2',
    '0:B5:4 5:G5:2 8:D5:4 13:B4:2',
    '0:D#5:6 8:B4:4 14:F#4:1',
    '0:E4:6 7:B4:1 8:D5:5', '0:A4:5 6:F#4:2 8:D4:4',
    '0:G4:4 6:B4:1 8:D5:3 12:G5:2', '0:E5:6 8:C5:2 10:B4:2 12:A4:3',
    '0:G4:3 4:B4:2 6:C5:6', '0:D5:5 6:B4:3 10:F#4:4',
    '0:A4:3 3:C5:2 6:F5:6 13:E5:2', '0:D#5:4 6:B4:3 10:D#5:2 12:F#5:3',
    '0:G5:4 6:E5:2 8:B5:3 12:G5:2', '0:F#5:6 6:D5:2 8:A5:3 12:F#5:2',
    '0:D#5:4 5:B4:2 7:F#5:3 10:A5:3', '0:G5:5 6:E5:4 12:D5:2',
    '0:C5:3 4:B4:2 6:A4:2 8:E5:5', '0:G5:4 4:E5:3 8:C5:2 11:G4:3',
    '0:A4:3 3:D5:3 6:F#5:2 8:A5:4 13:G5:2', '0:F#5:3 4:D#5:2 6:B4:3 12:F#4:3'
]


def music():
    band.phrases[:] = MELODY
    band.score()
    for bar, chord in enumerate(band.changes):
        beat = 16 * bar
        notes = band.harmony[chord][1]
        if 16 <= bar < 22:
            # Half-time, only the softly displaced piano answers.
            for sub, idx in [(3, 1), (6, 2), (12, 0)]:
                band.put('bell_keys', beat+sub+.05, band.keys(notes[idx], 3), .13, -.43)
        else:
            for sub in ([0, 7, 13] if bar % 2 else [0, 5, 8, 14]):
                band.put('kit', beat + sub, band.kit('tom', 108 if sub == 0 else 154), .24, .20)
            for sub, idx in [(1,0), (4,2), (7,1), (11,2), (13,3)]:
                band.put('bell_keys', beat + sub, band.keys(notes[idx] + 12, 1.2), .097, .44)
    mix = np.zeros_like(band.tracks['kit'])
    for part, level in dict(theme=1.05,kit=1.06,electric_bass=1.05,bell_keys=.85,guitars=.69).items():
        tr = band.tracks[part] * level
        for delay in [37,83,129]:
            tr += np.roll(tr[:, ::-1], delay*48, axis=0)*.065
        mix += tr
    band.write(OUT / 'dual_core.wav', np.tanh(mix*.94)*.79)


if __name__ == '__main__':
    music()
