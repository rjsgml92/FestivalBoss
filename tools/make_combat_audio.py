"""Rebuild the 21 original combat cues. Run after the two music generators.

No external samples. All clips are 44.1 kHz mono signed 16-bit PCM. The three
player pairs are mixed on the same physics tick. Results and music are untouched.
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
TAU = 2 * np.pi
DEST = Path(__file__).resolve().parents[1] / "assets/audio"
# Inharmonic modes of a short blade, keycap, latched door and suspended plate.
EDGE = (1, 1.054, 1.62, 2.33, 3.17, 4.51, 5.23)
KEY = (1, 1.68, 2.14, 3.43, 5.12)
STEEL = (1, 1.41, 2.68, 3.89, 4.30, 5.77, 7.04)
PLATE = (1, 1.24, 1.82, 2.66, 3.25, 4.93)


class Sound:
    def __init__(self, duration, seed):
        self.x = np.zeros(round(duration * RATE))
        self.rng = np.random.default_rng(seed)

    def layer(self, at, length):
        start = round(at * RATE)
        part = self.x[start:start + round(length * RATE)]
        return part, np.arange(len(part)) / RATE

    def air(self, at, duration, low, high, amp, peak=.006, decay=5):
        """An asymmetric pressure pulse through a band of turbulent air."""
        out, t = self.layer(at, duration)
        noise = self.rng.normal(size=len(t))
        y = sosfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), noise)
        env = np.minimum(t / peak, 1) ** 1.6
        env *= np.exp(-np.maximum(t - peak, 0) * decay / duration)
        out += amp * env * y / max(y.std(), 1e-8) * np.minimum(1, (duration-t)/.004)

    def ring(self, at, freq, duration, amp, modes, attack=.00045, damping=5):
        """Decoupled resonators. Higher modes decay faster than the body."""
        out, t = self.layer(at, duration)
        wave = np.zeros_like(t)
        for i, ratio in enumerate(modes):
            hz = freq * ratio * self.rng.uniform(.992, 1.008)
            if hz > 14800:
                continue
            phase = TAU * hz * t + self.rng.uniform(0, TAU)
            strength = amp * self.rng.uniform(.75, 1.12) / (1 + i*.38)
            wave += strength * np.sin(phase) * np.exp(-(damping + .70*i)*t/duration)
        out += wave * np.minimum(1, t/attack) * np.minimum(1, (duration-t)/.006)

    def body(self, at, pitch, length, amp):
        """Short compression at impact followed by a slower low-frequency tail."""
        out, t = self.layer(at, length)
        phase = TAU * pitch * (t + .006 * (1 - np.exp(-t/.0035)))
        out += amp * np.sin(phase) * np.minimum(1, t/.001) * np.exp(-6*t/length)
        self.air(at, length*.74, 65, 280, amp*.30, .002)

    def gust(self, at, length, amp, scale=1):
        # The leading edge moves across the high bands, then the wake fills in below.
        self.air(at, length*.62, 1770*scale, 7290*scale, amp*.28, length*.09)
        self.air(at, length*.78, 590*scale, 2450*scale, amp*.49, length*.16)
        self.air(at, length*.91, 235*scale, 1060*scale, amp*.65, length*.255)
        self.air(at, length, 62*scale, 352*scale, amp*.71, length*.31, 4)

    def grit(self, at, length, count, amp):
        for t in sorted(self.rng.uniform(0, length, size=count)):
            vol = amp * (1 - t/length) * self.rng.uniform(.44, 1.08)
            self.air(at+t, .015, 1150, 8900, vol, .00045)
            self.ring(at+t, self.rng.uniform(440, 2400), .028, vol*.55, KEY)

    def write(self, name, peak, room=.08):
        # Early classroom reflections only. Wet tails must not mask a following cue.
        dry = np.tanh(self.x)
        x = dry.copy()
        for delay, gain in ((.0081,.57), (.0153,-.76), (.0274,.62), (.0412,.42), (.0597,-.24)):
            n = round(delay*RATE)
            x[n:] += room * gain * dry[:-n]
        x = sosfilt(butter(2, [40, 14800], btype="bandpass", fs=RATE, output="sos"), x)
        x *= np.minimum(1, np.arange(len(x))[::-1]/400)
        data = np.rint(x * (peak * 32767 / abs(x).max())).astype("<i2")
        assert data.ndim == 1 and data[-1] == 0 and abs(data).max() < 31700
        assert np.any(abs(data[:220]) > 25), name
        wavfile.write(DEST / (name + ".wav"), RATE, data)


def player():
    for i, (length, scale, pitch) in enumerate(((.165, 1.06, 1128), (.183, .85, 946), (.176, 1.12, 1364))):
        suffix = ("", "_2", "_3")[i]
        s = Sound(length, 512+i)
        # Light shear sweeps up the blade and down into a long breath of air.
        s.air(0, length, 630, 4700, .108, .023, 3.5)
        s.air(0, length*.72, 4480, 10800, .071, .012, 3.40)
        for k, f in enumerate((1240, 2110, 3470, 5070, 3190, 1750, 1040)):
            hz = f * scale
            s.air(k*length*.058, length*.47, hz*.86, hz*1.14,
                  (.127,.168,.156,.115,.095,.078,.058)[k], length*.083, 4)
        s.air(.003, length-.003, 311, 1290, .135, length*.27, 4)
        s.write("swing"+suffix, .237, .08)

        s = Sound(.184, 624+i)
        # Friction begins immediately. Edge contact follows inside the same swing.
        contact = (.024, .031, .028)[i]
        s.air(0, .088, 2450, 9150, .117, .009, 3.9)
        for k in range(5):
            s.air(.004+k*.006, .030, 1400+k*415, 6070+k*670, .135, .002)
        s.air(contact, .043, 740, 5120, .114, .0012)
        s.ring(contact, pitch, .149, .41, STEEL, .0013, 3.7)
        s.ring(contact+.003, pitch*1.758, .144, .260, EDGE, .002, 4.1)
        if i == 2:
            s.ring(contact+.009, 2143, .143, .450, EDGE, .0012, 3.1)
        s.write("strike"+suffix, (.485, .485, .57)[i], .116)

    s = Sound(.396, 678)
    s.air(0, .054, 610, 4800, .57, .0006)
    s.body(.001, 81, .36, 1.23)
    s.ring(.002, 218, .156, .57, PLATE)
    s.air(.014, .21, 147, 1060, .49, .004)
    s.grit(.008, .155, 21, .22)
    s.write("hit", .58, .21)

    # A bright, sustained clash reserved exclusively for the reflected shot.
    s = Sound(.63, 710)
    s.air(0, .042, 2500, 11100, .63, .0008)
    s.body(0, 152, .149, .65)
    s.ring(0, 866, .27, .41, PLATE)
    s.ring(.002, 1482, .60, .59, STEEL, .0004, 3.9)
    s.ring(.006, 2146, .52, .31, EDGE, .001, 4.5)
    s.grit(.011, .21, 25, .19)
    s.air(.008, .20, 1470, 5200, .14, .015)
    s.write("parry", .57, .16)


def charge():
    # Increasingly close catches in a steel ratchet. Rush starts at 1.05 seconds.
    s = Sound(1.02, 95)
    s.air(0, 1.0, 64, 560, .26, .89)
    s.air(.14, .86, 885, 2700, .089, .76)
    for i, t in enumerate((0, .30, .55, .74, .88)):
        s.air(t, .066, 2000, 9200, .33, .001)
        s.ring(t, 410 + i*29, .16, .42, STEEL)
        s.ring(t+.014, 1260 + i*62, .112, .16, EDGE)
        s.body(t, 131, .096, .35)
    s.write("lock_on", .44, .15)

    s = Sound(.39, 109)
    s.air(0, .067, 440, 3230, .36, .001)
    s.body(0, 98, .182, .49)
    s.gust(.004, .36, .33, .74)
    s.air(.018, .364, 350, 3420, .30, .155, 5)
    s.air(.029, .348, 78, 890, .49, .201, 6)
    s.air(.034, .337, 1800, 7850, .136, .130, 5)
    s.grit(.015, .175, 13, .091)
    s.write("rush", .47, .12)

    s = Sound(.45, 111)
    s.gust(0, .245, .52, 1.33)
    s.air(0, .09, 2360, 11600, .62, .0007)
    s.body(.004, 89, .32, .97)
    s.ring(.001, 688, .38, .52, EDGE)
    s.ring(.008, 1035, .29, .36, STEEL)
    s.air(.042, .271, 996, 4400, .21, .032)
    s.grit(.017, .22, 19, .22)
    s.write("cut", .59, .23)

def patterns():
    # Two hollow knocks for the red warning, three for the shockwave.
    s = Sound(.38, 2)
    for t in (0, .145):
        s.ring(t, 328, .19, .46, PLATE)
        s.air(t, .065, 820, 4900, .29, .0008)
        s.body(t, 176, .17, .48)
        s.ring(t+.009, 971, .115, .14, STEEL)
    s.write("warning", .43)

    s = Sound(.44, 3)
    for i, t in enumerate((0, .127, .254)):
        s.air(t, .077, 400, 2400, .29, .003)
        s.body(t, 109-i*11, .18, .9)
        s.ring(t, 185-i*12, .13, .39, PLATE)
        s.air(t, .161, 100, 800, .26, .044)
    s.write("pulse", .47, .22)

    s = Sound(.52, 5)
    for i, freq in enumerate((1043, 751, 493)):
        t = i * .107
        s.ring(t, freq, .161, .32, EDGE)
        s.air(t, .091, 1570, 7200, .26, .001)
    s.grit(.001, .396, 40, .19)
    s.gust(.14, .34, .275, .76)
    s.body(.237, 79, .25, .65)
    s.write("fall", .47, .21)

    # Buzz under pressure, concentrated in the mids so the beam reads on laptops.
    s = Sound(.58, 15)
    s.air(0, .041, 1900, 10900, .53, .0007)
    s.ring(0, 1810, .138, .25, EDGE)
    s.body(.001, 127, .266, .84)
    s.air(.002, .541, 470, 1620, .27, .049, 1.4)
    s.air(.011, .53, 2870, 7280, .16, .061, 1.95)
    s.gust(.06, .52, .48, .89)
    _, t = s.layer(0, .58)
    s.x *= .78 + .17*np.cos(TAU*87*t) + .05*np.sin(TAU*197*t)
    s.write("beam", .48, .103)

    # Half-open glass rattling into an incoming group of gold projectiles.
    s = Sound(.45, 21)
    s.gust(0, .41, .22, .86)
    for i, f in enumerate((646, 802, 984)):
        at = .068*i
        s.ring(at, f, .28, .31, STEEL)
        s.air(at, .035, 1200, 5900, .19, .001)
    s.grit(.005, .18, 11, .095)
    s.write("packet", .42, .12)

    s = Sound(1.0, 131)
    for i, t in enumerate((0, .069, .12, .23, .34, .412, .53, .647, .69, .84)):
        # Key down, switch housing resonance and separate spring release.
        f = s.rng.uniform(392, 525) if i < 9 else 301
        s.ring(t, f, .063, .44, KEY)
        s.air(t, .035, 800, 6040, .33, .0006)
        s.air(t+.006, .053, 210, 1420, .18, .001)
        s.ring(t+.021, f*2.07, .034, .152, STEEL)
        s.air(t+.021, .024, 2020, 8800, .137, .0006)
    s.write("typing", .44, .091)

    s = Sound(.68, 220)
    for i in range(3):
        t = i * .18
        s.gust(t, .185, .47, .94)
        s.ring(t, 507-i*18, .12, .34, PLATE)
        s.air(t, .054, 1500, 8800, .42, .001)
        s.body(t, 128-i*10, .22, .83)
        s.grit(t+.005, .083, 9, .15)
    s.write("compile", .49, .18)


def rewards():
    # A musical two-note pickup, a crackling discharge and the room reveal.
    s = Sound(.55, 245)
    for t, hz in ((0, 593), (.089, 888)):
        s.ring(t, hz, .41, .42, (1, 2.004, 2.98, 5.1), .0018, 4)
        s.air(t, .064, 940, 5150, .146, .001)
        s.ring(t+.018, hz*1.99, .263, .093, EDGE)
    s.grit(.017, .214, 10, .084)
    s.write("fix", .43, .26)

    s = Sound(.82, 310)
    s.air(0, .15, 510, 7600, .28, .043)
    s.grit(.002, .18, 18, .45)
    s.ring(.001, 1071, .21, .29, STEEL)
    s.air(.066, .059, 1530, 11400, .88, .00065)
    s.body(.069, 74, .655, 1.29)
    s.ring(.069, 248, .41, .48, PLATE)
    s.air(.067, .53, 85, 1580, .57, .008)
    s.grit(.104, .58, 52, .31)
    for i in range(6):
        s.ring(.093+i*.063, s.rng.uniform(844, 1915), .28, .20/(1+i*.38), EDGE)
    s.write("burst", .62, .30)

    s = Sound(1.63, 366)
    s.body(0, 117, .29, .55)
    s.ring(0, 327, .54, .32, PLATE)
    s.air(.006, .90, 134, 731, .44, .74)
    s.air(.004, .96, 1018, 6330, .21, .68)
    s.grit(.16, .69, 47, .165)
    s.air(.748, .61, 84, 2330, .65, .012)
    s.body(.746, 67, .79, 1.1)
    s.grit(.75, .77, 32, .31)
    for f in (326, 491, 737):
        s.ring(.756, f, .851, .2, STEEL, .003, 4.3)
    s.write("override", .52, .29)


if __name__ == "__main__":
    player()
    charge()
    patterns()
    rewards()
