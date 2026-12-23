"""Create original combat cues at 44.1 kHz. No external samples."""
from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
import wave

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "assets/audio"


def render(name, duration, seed, sound):
    rng = Random(seed)
    smooth = 0.0
    samples = array("h")
    for i in range(round(duration * RATE)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        smooth += (noise - smooth) * 0.14
        edge = min(t / 0.004, 1, (duration - t) / 0.025)
        value = sound(t, noise - smooth, smooth) * edge
        samples.append(round(max(-0.95, min(0.95, value)) * 32767))
    with wave.open(str(OUT / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(samples.tobytes())


def tone(cycles):
    return sin(2 * pi * cycles)


render("dash_step", .19, 136, lambda t, air, cloth:
       .46 * air * min(t * 135, 1) * exp(-23 * t) + .40 * cloth * exp(-11 * t)
       + .12 * tone(94 * t - 150 * t * t) * exp(-33 * t))
render("dash_ready", .105, 137, lambda t, air, cloth:
       (.20 * tone(1480 * t) + .10 * tone(2331 * t) + .15 * air) * exp(-49 * t))
render("player_impact", .28, 139, lambda t, air, cloth:
       .64 * tone(59 * t + 1.4 * (1-exp(-25*t))) * exp(-22*t)
       + .46 * air * exp(-44*t) + .25 * cloth * exp(-14*t))
render("lens_charge", .62, 140, lambda t, air, cloth:
       (.25 * tone(72*t+100*t*t) + .16 * tone(187*t+184*t*t) + .22 * air)
       * min(1, t * 4) * (.76 + .24 * tone(13*t)))
render("lens_blast", .73, 141, lambda t, air, cloth:
       .50 * tone(62*t + 2.0 * (1-exp(-19*t))) * exp(-14*t)
       + (.32 * tone(82*t) + .23 * tone(198*t + .22 * tone(31*t)) + .28 * air)
       * (.61 + .39 * tone(22*t)) * min(1, max(0, (.62-t)*23))
       + .32 * air * exp(-27*t) + .25 * cloth * exp(-4*t))
render("permission_ok", .54, 250, lambda t, air, cloth:
       sum(.14 * tone(hz * max(0, t - delay)) * exp(-10 * max(0, t-delay))
           * min(1, max(0, (t-delay)*300))
           for hz, delay in ((392,0), (587,.07), (784,.14), (1175,.19))))

# The school's announcement chime: two soft struck bars, ding, dong.
render("chime", 1.5, 260, lambda t, air, cloth:
       sum(.20 * (tone(hz * u) + .35 * tone(hz * 2.76 * u) * exp(-9 * u) + .18 * tone(hz * 5.4 * u) * exp(-22 * u))
           * exp(-3.4 * u) * min(1, u * 260)
           for hz, u in ((659.3, t), (523.3, max(0, t - .42)))))

# The blade rings off a guarded bug: one short dull "ting", unlike the parry.
render("deflect", .22, 261, lambda t, air, cloth:
       .5 * (tone(1870 * t) * exp(-26 * t) + .5 * tone(2930 * t) * exp(-40 * t) + .5 * tone(410 * t) * exp(-55 * t)) * min(1, t * 900))
