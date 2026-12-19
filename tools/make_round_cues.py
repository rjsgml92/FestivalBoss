"""Original round sounds. Run with Python, NumPy and SciPy."""
from pathlib import Path

import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, sosfilt

OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
RATE = 44100
rng = np.random.default_rng(9404)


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

    def grit(self, time, duration, lo, hi, level, crush=1, decay=5, attack=.001):
        x = np.repeat(rng.normal(size=int(RATE*duration/crush)),crush)
        x = sosfilt(butter(2,[lo,hi],fs=RATE,btype='bandpass',output='sos'),x)
        self._layer(time,x/max(1e-5,x.std()),level,duration,decay,attack)

    def save(self, name, peak=.46):
        x = np.tanh(self.data)
        x *= np.minimum(1,np.arange(len(x))[::-1]/340)
        write(OUT/(name+'.wav'),RATE,np.rint(x*peak*32767/abs(x).max()).astype('<i2'))


def make():
    # Hollow double alarm, a bright ascending cue reserved for a parry.
    c = Cue(.38)
    for at in (0,.145):
        c.note(at,493,415,.19,.42)
        c.note(at,246,207,.17,.36,'thud')
        c.grit(at,.08,1800,4800,.11)
    c.save('warning',.36)
    c = Cue(.45)
    for i,p in enumerate([659,988,1318]):
        c.note(.071*i,p,p*1.01,.29,.47,'glass')
        c.note(.071*i,p/2,p/2,.13,.25)
    c.save('packet')
    # Sweep and a separate short, woody crack for a landed hit.
    c = Cue(.15)
    c.grit(0,.13,600,6100,.43,2,4,.029)
    c.note(.009,845,84,.134,.35,'sine')
    c.save('swing',.27)
    c = Cue(.14)
    c.grit(0,.088,1120,8800,.41,4)
    c.note(0,251,63,.13,.76,'thud')
    c.note(.012,1046,480,.08,.3)
    c.save('strike',.38)
    c = Cue(.39)
    c.grit(0,.32,410,4300,.46,6)
    c.note(0,174,34,.34,.93,'thud')
    for i,f in enumerate((392,294,185,123)):
        c.note(.035*i,f,f*.79,.09,.55)
    c.save('hit',.52)
    c = Cue(.63)
    c.grit(0,.09,3500,11400,.4)
    c.note(0,550,1670,.09,.47,'sine')
    for i,f in enumerate((1568,2349,2093)):
        c.note(.045*i,f,f*.998,.46,.43,'glass')
        c.note(.05*i,f/2,f/2,.19,.3)
    c.save('parry',.52)
    # Keycap transients precede the compile attack. A separate crackle marks launch.
    c = Cue(1.0)
    for i,t in enumerate([0,.069,.12,.23,.34,.412,.53,.647,.69,.84]):
        c.grit(t,.039,840,6850,.44,2)
        c.note(t,415+i%3*89,206,.067,.32,'thud')
        c.note(t+.006,330+i*33,330+i*33,.034,.17)
    c.save('typing',.37)
    c = Cue(.68)
    for i in range(3):
        c.note(i*.18,830,105,.278,.55)
        c.note(i*.18,180,65,.233,.52,'thud')
        c.grit(i*.18,.15,1600,4900,.14,5)
    c.save('compile')
    c = Cue(.56)
    c.note(0,1190,125,.53,.39,'sine',2.5)
    c.note(.015,588,235,.49,.28,'chip')
    c.grit(0,.5,1100,5500,.19,4,3)
    c.save('beam',.32)
    c = Cue(.55)
    for i,f in enumerate((587,784,1175,1568)):
        c.note(.057*i,f,f,.28,.4,'glass')
    c.save('fix')
    c = Cue(.82)
    c.note(0,329,1975,.104,.52,'chip',1)
    c.note(.096,170,34,.61,1.1,'thud')
    c.grit(.096,.58,140,6100,.47,3,6)
    for k in range(8):
        c.note(.13+.06*k,1568*2**(-k/12),880,.137,.25,'glass')
    c.save('burst',.62)
    c = Cue(1.63)
    c.grit(0,.9,1300,7500,.25,4,1.8,.4)
    for i,f in enumerate([165,330,494,659,988,1318,1976]):
        c.note(i*.102,f,f*1.13,.36,.36)
    c.note(.77,197,38,.84,.94,'thud')
    c.grit(.77,.82,300,8300,.37,2)
    c.save('override',.5)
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
