"""Result jingles only. The other effects are built by make_combat_audio.py."""
from pathlib import Path

import numpy as np
from scipy.io.wavfile import write

OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
RATE = 44100


class Cue:
    def __init__(self, seconds):
        self.data = np.zeros(round(seconds * RATE))

    def _layer(self, time, x, amp, length, decay, attack=.001):
        t = np.arange(len(x))/RATE
        y = x * amp * np.minimum(1, t / attack) * np.exp(-t * decay/length)
        y *= np.clip((length - t)/.006, 0, 1)
        start = round(RATE * time)
        n = min(len(x),len(self.data)-start)
        self.data[start:start+n] += y[:n]

    def note(self, time, pitch, dest, length, level, kind='chip', decay=4):
        t = np.arange(round(RATE*length))/RATE
        progress = t/length
        if kind == 'chip':
            progress = np.floor(progress*9)/9
        p = 2*np.pi*np.cumsum(pitch*(dest/pitch)**progress)/RATE
        if kind == 'chip':
            x = np.tanh(2.7*(np.sin(p)+.35*np.sin(2*p)))
        elif kind == 'glass':
            x = np.sin(p) + .48*np.sin(p*2.72) + .19*np.sin(p*4.08)
        elif kind == 'thud':
            x = np.sin(p + 1.66*np.sin(1.98*p)*np.exp(-34*t))
        else:
            x = np.sin(p)
        self._layer(time,x,level,length,decay)

    def save(self, name, peak=.46):
        x = np.tanh(self.data)
        x *= np.minimum(1,np.arange(len(x))[::-1]/340)
        write(OUT/(name+'.wav'),RATE,np.rint(x*peak*32767/abs(x).max()).astype('<i2'))


def make():
    for name, notes in [('clear',[659,784,988,1568,1318]),('retry',[392,370,294,247,165])]:
        c = Cue(1.19)
        for i,f in enumerate(notes):
            t = i*.112
            c.note(t,f,f,.53,.35,'glass' if name=='clear' else 'sine')
            c.note(t,f/2,f/2,.24,.21)
            if i == 4:
                c.note(t,f/4,f/4,.69,.46,'thud')
        c.save(name,.45)


if __name__ == '__main__':
    make()
