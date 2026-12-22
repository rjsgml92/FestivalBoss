"""Original boss sounds. Shape deterministic noise and decaying metal-like resonances."""
from array import array
from math import exp, pi, sin, tanh
from pathlib import Path
from random import Random
import wave

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "assets/audio"


def tone(cycles):
    return sin(2 * pi * cycles)


def resonance(t, partials):
    return sum(level * tone(hz*t) * exp(-decay*t)
               for hz, level, decay in partials)


def swell(t, attack, release, duration):
    return min(1.0, t / attack, max(0.0, (duration-t) / release))


def render(name, duration, seed, sound, peak=.59):
    rng = Random(seed)
    low = mid = high = 0.0
    data = []
    for i in range(round(duration*RATE)):
        t = i/RATE
        n = rng.uniform(-1,1)
        low += (n-low)*.008
        mid += (n-mid)*.059
        high += (n-high)*.32
        body, grain, grit = 7.0*low, 3.0*(mid-low), 1.5*(high-mid)
        edge = swell(t,.0016,.027,duration)
        data.append(tanh(sound(t,body,grain,grit))*edge)
    scale = 32767*peak/max(max(abs(y) for y in data),1e-9)
    frames = array("h", (round(y*scale) for y in data))
    with wave.open(str(OUT/(name+".wav")), "wb") as out:
        out.setparams((1,2,RATE,0,"NONE","not compressed"))
        out.writeframes(frames.tobytes())


def slam(t, body, grain, grit, hz, decay=17):
    return ((.70*body+.52*grain+.37*grit)*exp(-decay*t)
            + .62*tone(hz*t+1.9*(1-exp(-23*t)))*exp(-20*t))


def relay(t, body, grain, grit, hz):
    return (.77*grit+.26*grain)*exp(-79*t) + resonance(t,(
        (hz,.55,32),(hz*1.67,.44,42),(hz*2.86,.24,59)))


# Compression chamber clicks, a struck casing, turbulent current, and relay release.
render("boss_lens_prime", .62, 419, lambda t,b,m,h:
       .59*swell(t,.34,.055,.62)*(.31*tone(83*t+79*t*t)+.44*m+.31*b)
       + sum(relay(t-d,b,m,h,252+140*d)*.32 for d in (.028,.27,.48) if t>=d))
render("boss_lens_launch", .235, 421, lambda t,b,m,h:
       slam(t,b,m,h,75,17)+resonance(t,((216,.44,25),(381,.36,34),(709,.35,53),(1425,.12,64))),.69)
render("boss_lens_body", .573, 424, lambda t,b,m,h:
       (.67*b+.58*m+.32*h + .40*tone(118*t+.15*tone(24*t))
        + .20*tone(247*t+.12*tone(19*t)))
       * (.77+.17*tone(23*t)+.10*tone(11*t)) * swell(t,.044,.07,.573),.34)
# A short relay reset before the AI room's returning sweep.
render("boss_lens_reprime", .285, 438, lambda t,b,m,h:
       .52*relay(t,b,m,h,271) + swell(t,.11,.027,.285) *
       (.43*m+.27*tone(127*t+412*t*t)+.23*tone(262*t+720*t*t)),.44)
render("boss_lens_release", .43, 427, lambda t,b,m,h:
       (.47*b+.71*m+.39*h)*exp(-11*t) + resonance(t,((173,.50,17),(309,.30,20),(902,.18,46))),.43)
render("boss_rush_drive", .39, 430, lambda t,b,m,h:
       slam(t,b,m,h,83,25) + (.58*b+.87*m+.34*h)*swell(t,.046,.15,.39),.56)
render("boss_rush_plant", .21, 431, lambda t,b,m,h:
       slam(t,b,m,h,112,31)+resonance(t,((235,.23,34),(418,.08,70))),.48)
render("boss_rush_slice", .36, 434, lambda t,b,m,h:
       (.20*b+.74*m+.79*h)*swell(t,.016,.23,.36)*exp(-5*t)
       + resonance(t,((183,.38,18),(297,.20,24),(536,.48,43),(1160,.28,49))),.61)
render("boss_gold_launch", .22, 444, lambda t,b,m,h:
       relay(t,b,m,h,317)+.27*m*exp(-19*t),.49)
render("boss_compile_shot", .155, 455, lambda t,b,m,h:
       slam(t,b,m,h,112,31)+relay(t,b,m,h,249)*.46,.58)
render("boss_error_arm", .11, 455, lambda t,b,m,h:
       relay(t,b,m,h,419)*.61+.24*m*exp(-27*t),.36)
render("boss_error_ignite", .28, 456, lambda t,b,m,h:
       slam(t,b,m,h,103,15)+resonance(t,((258,.23,20),(459,.22,25),(912,.15,40))),.58)
render("boss_mic_impact", .42, 458, lambda t,b,m,h:
       slam(t,b,m,h,68,13)+(.34*m+.58*b)*exp(-9*t)
       +resonance(t,((179,.44,17),(296,.25,19))),.65)
render("boss_cross_ignite", .31, 459, lambda t,b,m,h:
       slam(t,b,m,h,99,19)+resonance(t,((173,.65,28),(284,.37,31),(575,.16,43))),.63)
render("boss_data_land", .44, 461, lambda t,b,m,h:
       slam(t,b,m,h,86,13)+resonance(t,((192,.51,13),(318,.39,20),(607,.24,32)))
       + (.51*m+.50*h)*swell(t,.002,.13,.19)*exp(-7*t),.68)
render("boss_reflect_arrival", .30, 467, lambda t,b,m,h:
       relay(t,b,m,h,399)*.66+resonance(t,((233,.47,20),(592,.36,24),(904,.25,32))),.51)
render("student_hit_heavy", .29, 468, lambda t,b,m,h:
       slam(t,b,m,h,97,22)+(.66*m+.27*h)*exp(-25*t)
       +resonance(t,((202,.53,30),(319,.37,36),(493,.24,40))),.63)
