"""Render 'After the Last Bell'. Original 32-bar score and phase-locked second layer.
Run with Python, NumPy and SciPy. No samples or external sound banks.
"""
import argparse
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, sosfilt

ROOT = Path(__file__).resolve().parents[1]
RATE = 48000
STEP = 4800  # 16th note at 150 BPM
LENGTH = 32 * 16 * STEP
PI = np.pi
TAU = PI * 2
rng = np.random.default_rng(32419)
tracks = {name: np.zeros((LENGTH, 2), np.float32)
          for name in ('kit', 'electric_bass', 'guitars', 'bell_keys', 'theme', 'overclock')}


def seconds(d):
    return np.arange(round(d * RATE)) / RATE


def hz(pitch):
    return 440.0 * 2 ** ((pitch - 69) / 12)


def window(t, a=.002, r=.012):
    return np.minimum(1, t / a) * np.minimum(1, (t[-1] - t) / r)


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, (lo, hi), fs=RATE, btype="bandpass", output="sos"), x)


def put(part, step, x, vol, pan=0):
    i = round(step * STEP) % LENGTH
    a = (pan + 1) * PI / 4
    data = (vol * x)[:, None] * np.array([np.cos(a), np.sin(a)])
    count = min(LENGTH - i, len(data))
    tracks[part][i:i+count] += data[:count]
    tracks[part][:len(data)-count] += data[count:]


def kit(sound, tune):
    t = seconds({'hat': .082, 'wash': .36, 'crash': 1.34, 'kick': .32}.get(sound,.27))
    n = rng.standard_normal(t.size)
    if sound == 'kick':
        x = np.sin(TAU*(51*t+3.5*(1-np.exp(-51*t)))) * np.exp(-13*t)
        x += .29*band(n,1300,6000)*np.exp(-235*t)
        x = np.tanh(x*1.68)
    elif sound == 'snare':
        x = .8*np.sin(TAU*(tune*t+.45*(1-np.exp(-110*t))))*np.exp(-28*t)
        x += .4*np.sin(TAU*336*t)*np.exp(-43*t)
        x += band(n,1150,12000)*.62*np.exp(-19*t) + band(n,380,2800)*.39*np.exp(-14*t)
        x = np.tanh(x*1.42)
    elif sound == 'tom':
        x = np.sin(TAU*(tune*t+2*(1-np.exp(-28*t))))*np.exp(-13*t)
        x += .25*band(n,870,3200)*np.exp(-110*t)
    else:
        attack = .09 if sound == 'crash' else .028
        x = band(n,5700,15300) + .32*band(n,3000,12400)
        x += .12*sum(np.sign(np.sin(TAU*f*t)) for f in (4321,5364,6232,7181))
        x *= .67*np.exp(-5.6*t/t[-1]) + .33*np.exp(-t/attack)
    return x * window(t, .0006, .01)


def bass(note, steps):
    t = seconds(steps*.1)
    f = hz(note)
    p = TAU * (t*f + .07*(1-np.exp(-141*t)))
    v = np.sin(p)+.56*np.sin(2*p) + .43*np.sin(3*p)*np.exp(-7*t)
    v += .14*np.sin(5*p)*np.exp(-6*t) + .15*np.sin(8*p)*np.exp(-38*t)
    return np.tanh(v*1.3)*window(t,.001,.021)*np.exp(-2.0*t)


def guitar(root, steps, side, mute):
    # Two slightly different performances, separate pick attacks, cabinets and pitch drift.
    t = seconds(.1*steps+.013)
    x = np.zeros_like(t)
    for k, offset in enumerate((0,7,12)):
        f = hz(root+offset+side*.045+rng.uniform(-.04,.04))
        s = np.maximum(0,t-k*.002)
        p = TAU*(f*s+.08*(1-np.exp(-48*s))+.03*np.sin(TAU*5.8*s))
        x += (np.sin(p)+.31*np.sin(2*p)+.16*np.sin(4*p)+.12*np.sin(5*p))*(1-.19*k)
    x += .35*band(rng.normal(size=len(t)),450,5300)*np.exp(-70*t)
    x = np.tanh(2.9*x*np.exp((-13 if mute else -2.3)*t))
    x = band(x,140,4300,3) + .46*band(x,1100,2500)
    return x*window(t,.001,.024)*np.exp((-5.3 if mute else -.9)*t)


def keys(note, steps):
    t = seconds(.1*steps+.21)
    p = TAU*hz(note)*t
    # Bell transient over a tine with a slow tremolo.
    x = np.sin(p+1.45*np.sin(2.004*p)*np.exp(-18*t))
    x += .41*np.sin(p*2.002)*np.exp(-5*t) + .15*np.sin(p*5.03)*np.exp(-9*t)
    return x*(.92+.08*np.sin(TAU*4*t))*window(t,.003,.15)*np.exp(-4.0*t)


def voice(note, steps, bend=False, reed=False):
    t = seconds(steps*.1+.022)
    f = hz(note)
    rise = .055 if bend else .009
    p = TAU*(f*t - f*rise*.105*(1-np.exp(-t/rise)))
    p += .42*np.sin(TAU*5.65*t)*np.minimum(t*3,1)
    x = np.sin(p+.53*np.sin(2*p)*np.exp(-14*t))
    width = .33 if reed else .24
    for h in range(2, min(15, int(11000/f))):
        x += (1.10 if reed else .77)*np.sin(PI*width*h)/h*np.sin(h*p)
    x += .20*np.sin(p*1.004+1.2) + .13*np.sin(p*.5)
    return x * window(t,.005,.035)*(.62+.38*np.exp(-8.4*t))


# E minor. Each group gives bass root and right-hand chord voicing.
harmony = {
    'Em':(28,[59,64,67,74]), 'C':(36,[60,64,67,71]), 'D':(38,[57,62,66,69]),
    'B':(35,[59,63,66,69]), 'Am':(33,[57,60,64,71]), 'G':(31,[59,62,67,71]),
    'F':(29,[57,60,65,71]), 'Bm':(35,[59,62,66,69]), 'D/F#':(30,[57,62,66,69]),
}
changes = ('Em C Am B Em G C B ' 'C D Bm Em Am D G B '
           'Em D/F# G Am C Bm F B ' 'C D B Em Am C D B').split()

# Hand-written sixteenth-note pickups, call and response, half-time middle and final turnaround.
phrases = [
    '0:E5:3 3:B4:1 4:D5:2 6:E5:4 11:G5:2 14:F#5:2',
    '0:E5:5 6:B4:2 9:G4:1 10:B4:3 14:A4:2',
    '0:C5:3 4:E5:2 6:B4:3 10:A4:2 13:G4:2',
    '0:F#4:2 3:A4:2 6:B4:4 11:D#5:2 14:F#5:2',
    '0:E5:3 3:B4:1 4:D5:2 6:E5:3 10:G5:3 14:B5:2',
    '0:A5:4 5:G5:2 7:D5:4 12:B4:3',
    '0:C5:3 3:D5:1 4:E5:5 10:G5:2 12:E5:2 14:D5:2',
    '0:D#5:6 7:B4:1 8:B4:3 13:B4:1 14:D#5:2',
    '0:E5:6 6:G5:2 8:C6:4 13:B5:2',
    '0:A5:3 3:F#5:1 4:D5:3 8:A4:2 11:F#5:4',
    '0:D5:5 6:B4:2 8:F#5:4 13:A5:3',
    '0:G5:7 8:E5:3 12:B4:2 14:D5:2',
    '0:C5:3 4:E5:2 6:A5:4 11:G5:2 14:E5:2',
    '0:F#5:3 4:D5:2 6:A4:3 10:D5:2 12:F#5:3',
    '0:G5:5 6:B5:4 10:A5:2 12:G5:2 14:F#5:2',
    '0:D#5:7 10:F#5:2 12:D#5:2 14:B4:2',
    '0:E4:5 6:G4:2 10:B4:4', '2:A4:2 4:F#4:3 8:D4:6',
    '0:B3:3 4:D4:3 8:G4:8', '0:E4:3 3:G4:1 4:A4:6 12:C5:3',
    '0:B4:6 7:G4:2 10:E4:3 14:G4:2', '0:F#4:5 6:B4:6 12:D5:3',
    '0:C5:3 3:B4:1 4:A4:3 8:F4:4 12:A4:2 14:C5:2',
    '0:B4:4 5:F#4:2 8:B4:2 10:D#5:2 12:F#5:2 14:A5:2',
    '0:G5:4 4:E5:2 6:G5:2 8:C6:5 14:B5:2',
    '0:A5:3 3:F#5:1 4:D5:3 8:A4:2 11:D5:2 13:F#5:3',
    '0:D#5:4 4:B4:2 6:F#5:6 12:A5:3',
    '0:B5:6 6:G5:2 8:E5:3 12:B4:2 14:D5:2',
    '0:C5:3 4:E5:2 6:A5:4 11:G5:2 14:E5:2',
    '0:G5:3 3:E5:1 4:B4:4 10:C5:2 12:D5:2 14:E5:2',
    '0:F#5:3 3:A5:1 4:D6:4 9:A5:3 12:G5:2 14:F#5:2',
    '0:D#5:5 6:B4:2 8:D#5:3 12:F#5:1 13:E5:1 14:D#5:2',
]


def score():
    for bar, key in enumerate(changes):
        root, chord = harmony[key]
        base = 16*bar
        breakbeat = 16 <= bar < 22
        end = bar % 8 == 7
        chorus = bar % 16 >= 8
        kicks = ((0,3,6,10,12),(0,2,7,8,11),(0,3,6,8,10,14),(0,6,9,10))[bar%4]
        if breakbeat:
            kicks = (0,6,11)
        for i in kicks:
            put('kit',base+i,kit('kick',0),.64 if i%4 == 0 else .50)
        for i in ((8,) if breakbeat else (4,12)):
            put('kit',base+i+.03,kit('snare',rng.uniform(177,188)),.54,.04)
        if bar%2 and not end:
            put('kit',base+10.91,kit('snare',202),.095,-.12)
        for i in range(0,16,2):
            if end and i>=12:
                break
            put('kit',base+i+rng.uniform(-.03,.03),kit('wash' if i==14 and bar%2 else 'hat',0),
                .092 if i%4 else .061, -.28)
            if chorus and i == 0:
                put('overclock',base+i,kit('crash',0),.108,.23)
            put('overclock',base+i+1.01,kit('hat',0),.055,.28)
        if bar%4 == 0:
            put('kit',base,kit('crash',0),.16,.25 if bar%8 else -.32)
        if end or bar in (3,11,27):
            for k, f in enumerate((209,171,133,103)):
                put('kit',base+12+k,kit('tom' if k and end else 'snare',f),.19+k*.068,-.38+k*.25)
        bass_pattern = [(0,0,2.6),(3,0,.85),(4,12,1.3),(6,0,1.7),(8,7,1.6),(10,0,2.4),(13,12,1.4),(15,7,.92)]
        if bar % 2:
            bass_pattern = [(0,0,1.6),(2,0,1.8),(4,7,2.6),(7,0,.9),(8,0,2.9),(11,12,.9),(12,7,1.8),(14,0,1.5)]
        if breakbeat:
            bass_pattern = [(0,0,5.6),(6,7,1.6),(8,12,2.6),(11,7,3.7)]
        for i, shift, length in bass_pattern:
            put('electric_bass',base+i,bass(root+shift,length),.34 if not shift else .24)
        for side in [-1,1]:
            rhythm = [(0,2.8),(3,.94),(6,1.9),(8,1.75),(10,2.9),(14,1.62)]
            if chorus:
                rhythm = [(0,5.7),(6,1.8),(8,3.5),(12,2.5),(15,.88)]
            if breakbeat:
                rhythm = [(0,7.7),(10,4.2)]
            for i, length in rhythm:
                put('guitars',base+i+side*.042, guitar(root+12,length,side,length<=2),
                    .181 if not breakbeat else .067,side*.78)
            for i in ([2,5,7,10,11,14] if bar%2 else [2,3,5,7,9,12,15]):
                put('overclock',base+i+side*.03,guitar(root+12,.91,side,True),.136,side*.56)
        for i, j in enumerate((0,2,1,3,2,1,3,2)):
            put('bell_keys',base+i*2,keys(chord[j]+(12 if breakbeat else 0),1.8),
                .109 if breakbeat else .068, (-1)**i*.41)
            put('overclock',base+i*2+.99, keys(chord[3-j]+12,1.1),.052,(-1)**(i+1)*.57)
        for name in phrases[bar].split():
            beat, n, steps = name.split(':')
            beat, steps = int(beat), int(steps)
            note = (int(n[-1])+1)*12 + 'C.D.EF.G.A.B'.index(n[0]) + int('#' in n)
            start = base+beat+rng.uniform(-.034,.034)
            y = keys(note,steps) if breakbeat else voice(note,steps,steps>=5,chorus)
            put('theme',start,y,.217 if steps>1 else .169,-.03)
            put('theme',start+3,y,.053,.65)
            put('theme',start+6,y,.031,-.62)
            if steps>=3:
                harmony_note = max(k for x in chord for k in (x-12,x,x+12) if k<=note-3)
                put('overclock',start+.08,voice(harmony_note,steps,False,True),.129,.31)


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path),'wb') as w:
        w.setparams((2,2,RATE,0,"NONE","not compressed"))
        w.writeframes(np.rint(data.clip(-1,1)*32767).astype('<i2').tobytes())


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--stems', type=Path)
    args = cli.parse_args()
    score()
    # Circular returns preserve instrument tails across the loop point.
    for key, tr in tracks.items():
        if key == 'electric_bass':
            continue
        wet = .057 if key in ('kit','guitars') else .082
        for ms in (31,47,74,113):
            tr += np.roll(tr[:,::-1],ms*48,axis=0)*wet
    add = tracks['overclock']
    base = sum(v for k,v in tracks.items() if k!='overclock')
    peak = np.maximum(abs(base),abs(base+add))
    gain = .84 / np.maximum(1.04,peak.max(1)[:,None])
    write(ROOT/'assets/audio/night_lab_bgm.wav', base*gain)
    write(ROOT/'assets/audio/overclock.wav', add*gain)
    if args.stems:
        for k,v in tracks.items():
            write(args.stems / (k+'.wav'),v*gain)
    for tr in [base,base+add]:
        print('Loop seconds', LENGTH/RATE, 'peak', np.abs(tr*gain).max(),
              'RMS', np.sqrt(np.mean((tr*gain)**2)))
