"""The last blow and the ending song, from the same synth as the boss themes. No samples.
  ending_theme.wav  starts on the shattering room; bar 5 lands on the stamp, 7.85 s later
  last_breath.wav   frozen time before the final cut: one deep hit, a heartbeat, a held tension
  final_slash.wav   the final cut itself
Run: python tools/make_final_audio.py"""
import numpy as np

import make_boss_music as m

SR, db, secs, midi = m.SR, m.db, m.secs, m.midi
STAMP = 7.85            # Finale.STAMP - Finale.SHATTER
TAIL = 9                # quiet bars under the results

CH = {'Bb': (34, [58, 62, 65]), 'C': (36, [60, 64, 67]), 'F': (29, [57, 60, 65]), 'A': (33, [57, 61, 64]),
      'D': (38, [57, 62, 66]), 'G': (31, [59, 62, 67]), 'Bm': (35, [59, 62, 66]), 'Asus': (33, [57, 62, 64])}
RUN = ['Bb', 'C', 'F', 'A']
AFTER = ['D', 'G', 'Bm', 'A', 'D', 'G', 'Asus', 'A', 'D']
# The band does not drop out at the stamp: it plays on under the results and thins bar by bar.
PLAY = {5: 1.0, 6: 0.9, 7: 0.85, 8: 0.75, 9: 0.45}
# The exam's own motif (A G F C) comes back on top in bar 3, and resolves to D major.
LEAD = ['D5:6! F5:2 Bb5:8', 'A5:4 G5:4 E5:4 G5:4', 'A5:4! G5:4 F5:4 C5:4', 'E5:4 F5:4 G5:4 C#5:4', 'D5:12! A5:4']
SOFT = ['F#5:8 E5:4 D5:4', 'B4:8 D5:8', 'F#5:4 E5:4 D5:4 B4:4', 'C#5:12 E5:4', 'F#5:8 A5:8', 'G5:8 D5:8', 'E5:12 D5:4', 'C#5:16', 'D5:16']


def ending():
    s = m.Song(4 * 60 / (STAMP / 4), 4 + TAIL, 0.0, 1)
    st = s.step
    for b in range(1, 5 + TAIL):
        big = b <= 4
        root, tones = CH[RUN[b - 1] if big else AFTER[b - 5]]
        play = PLAY.get(b, 0.0)
        if b <= 9:
            for side, pan in ((0, -0.8), (1, 0.8)):
                s.put('gtr', s.at(b) + side * 0.008, m.guitar(root, 15 * st, False, side=side), 0.5 if big else 0.42 * play, pan)
        s.put('bass', s.at(b), m.bass_saw(root - (12 if root > 36 else 0), 15.5 * st), 0.85 if big else max(0.5, 0.8 * play))
        s.put('choir', s.at(b), m.pad(tones + [tones[0] - 12, tones[0] + 12], 16 * st, m.VOWEL_A, 7, 14, 0.03 if b in (1, 5) else 0.12, 0.8), 0.9 if big or b == 5 else max(0.5, 0.8 * play))
        if big:
            for i in (0, 6, 8) if b == 4 else (0, 6, 8, 14):
                s.put('kick', s.at(b, i), m.kick(150, 42, 0.02, 0.16, 0.3), 1.0 if i % 8 == 0 else 0.7, human=False)
                s.kicks.append(s.at(b, i))
            for i in (4, 12):
                s.put('snare', s.at(b, i), m.snare(190, 0.11), 1.0)
            for i in range(0, 16, 2):
                s.put('hat', s.at(b, i), m.hat(i % 4 == 2), 0.6, 0.3)
            for i in range(16):
                s.put('arp', s.at(b, i), m.chip(tones[(i * 2) % 3] + 12 + (12 if i % 4 == 3 else 0), st * 0.9, 0.25), 0.3, 0.4 if i % 2 else -0.4)
        else:
            if play > 0.0:
                # Half time: broad, proud, on the way home.
                for i in (0, 10):
                    s.put('kick', s.at(b, i), m.kick(150, 42, 0.02, 0.16, 0.3), 0.85 * play, human=False)
                    s.kicks.append(s.at(b, i))
                s.put('snare', s.at(b, 8), m.snare(190, 0.11), 0.8 * play)
                for i in range(0, 16, 2):
                    s.put('hat', s.at(b, i), m.hat(i % 4 == 2), 0.45 * play, 0.3)
            for i in (0, 4, 8, 12):
                s.put('bell', s.at(b, i), m.bell(tones[(i // 4) % 3] + 12, 4 * st), 0.4, -0.3 if i % 8 else 0.3)
        if b in (1, 3, 5):
            s.put('crash', s.at(b), m.crash(1.8), 1.0, 0.2)
        if b == 4:
            # A roll that throws the last chord.
            for i in range(8, 16):
                if i < 15:
                    s.put('snare', s.at(b, i), m.snare(210, 0.05, False), 0.25 + 0.06 * (i - 8))
            for k, f in enumerate((200, 160, 125, 100)):
                s.put('tom', s.at(b, 11 + k), m.tom(f), 0.6, -0.5 + k * 0.33)
        if b <= 5:
            s.put('lead', s.at(b), m.lead_pulse(m.notes(LEAD[b - 1]), st), 0.6)
            s.put('lead', s.at(b), m.lead_fm(m.notes(LEAD[b - 1]), st, 1.0, 1.2), 0.35, -0.2)
        else:
            s.put('soft', s.at(b), m.lead_fm(m.notes(SOFT[b - 5]), st, 1.0, 0.8), 0.4 + 0.2 * play)
            if play > 0.0:
                s.put('lead', s.at(b), m.lead_pulse(m.notes(SOFT[b - 5]), st), 0.42 * play)
    for at in (0.0, STAMP):
        t = secs(1.3)
        boom = np.sin(2 * np.pi * np.cumsum(28 + 40 * np.exp(-t / 0.2)) / SR) * np.exp(-t / 0.5)
        s.put('boom', at, np.tanh(1.5 * boom), 1.0 if at == 0 else 1.7, human=False)
        s.put('hit', at, m.kick(170, 46, 0.02, 0.2, 0.6), 1.0, human=False)
        s.put('hit', at, m.snare(170, 0.16), 0.9, human=False)
    s.tracks['gtr'] = m.cab(s.tracks['gtr'], 6500)
    levels = {'kick': -1, 'snare': -4, 'hat': -14, 'crash': -9, 'tom': -5, 'bass': -9, 'gtr': 0, 'choir': -8,
              'arp': -19, 'bell': -13, 'lead': -4, 'soft': -9, 'boom': -3, 'hit': 1}
    sends = {'snare': 0.3, 'choir': 0.5, 'lead': 0.35, 'soft': 0.5, 'bell': 0.5, 'arp': 0.3, 'gtr': 0.15, 'crash': 0.25, 'tom': 0.25}
    m.fold = lambda x, song: x[:song.n]
    # One sixteenth of silence, and the stamp.
    for name, buf in s.tracks.items():
        a, z = int((STAMP - st) * SR), int((STAMP - 0.012) * SR)
        buf[a:z] *= 0.06
    mix = m.master(s, levels, sends, 2.4, 6000, -14.0)
    # The last four bars loop under the results (arena.gd ENDING_LOOP): blend the seam.
    begin, end, n = int(round(s.at(10) * SR)), int(round((STAMP / 4 * 13) * SR)), int(0.15 * SR)
    ramp = np.linspace(0, 1, n)[:, None]
    mix[end - n:end] = mix[end - n:end] * (1 - ramp) + mix[begin - n:begin] * ramp
    return s, mix


def last_breath():
    n = int(3.7 * SR)
    t = secs(n / SR)
    x = np.zeros(n)
    hit = np.sin(2 * np.pi * np.cumsum(30 + 60 * np.exp(-t / 0.08)) / SR) * np.exp(-t / 0.55)
    x += 1.2 * hit + 0.5 * m.bp(m.rng.standard_normal(n), 300, 3000) * np.exp(-t / 0.05)
    ring = sum(np.sin(2 * np.pi * f * t) for f in (1174.7, 1661.2, 2349.3)) * np.exp(-t / 1.6) * 0.05
    x += ring
    for beat in np.arange(0.62, 3.6, 0.74):
        for off, amount in ((0.0, 0.95), (0.19, 0.6)):
            i = int((beat + off) * SR)
            u = secs(0.3)[:max(0, n - i)]
            x[i:i + len(u)] += amount * np.sin(2 * np.pi * np.cumsum(46 + 34 * np.exp(-u / 0.03)) / SR) * np.exp(-u / 0.09)
            # Small speakers have no 46 Hz: a knock they can play.
            x[i:i + len(u)] += 0.6 * amount * np.sin(2 * np.pi * np.cumsum(190 + 90 * np.exp(-u / 0.02)) / SR) * np.exp(-u / 0.06)
    u = t / t[-1]
    strings = sum(m.saw(m.hz(k + c), n) for k in (62, 69, 75) for c in (-0.07, 0.07))
    x += m.lp(strings, 2600) * 0.075 * (0.35 + 0.65 * u) * (0.8 + 0.2 * np.sin(2 * np.pi * 7 * t)) * np.minimum(1, t / 0.3)
    return m.edge(np.tanh(1.4 * x), 0.001, 0.05)


def final_slash():
    n = int(2.2 * SR)
    t = secs(n / SR)
    x = np.zeros(n)
    steel = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in ((2210, .5), (3170, .35), (4630, .25), (5870, .18)))
    x += 0.06 * steel + 0.45 * m.hp(m.rng.standard_normal(n), 1800) * np.exp(-t / 0.03)
    boom = np.sin(2 * np.pi * np.cumsum(27 + 120 * np.exp(-t / 0.045)) / SR) * np.exp(-t / 0.6)
    x += 1.7 * boom
    body = m.bp(m.rng.standard_normal(n), 90, 700) * np.exp(-t / 0.16)
    x += 1.5 * body
    g = m.cab(m.guitar(26, 1.1, False), 5000)[:n]
    x[:len(g)] += 0.9 * g
    c = m.crash(1.8)[:n]
    x[:len(c)] += 0.25 * c
    x = np.tanh(1.7 * x)
    wet = m.convolve(np.stack([x, x], 1) * 0.35, m.reverb_ir(1.8, 1.8, 4500, 3))[:n]
    return m.edge(x + wet.mean(1), 0.0003, 0.4)


if __name__ == '__main__':
    s, mix = ending()
    m.write('ending_theme', mix)
    print('ending', round(len(mix) / SR, 2), 's, bar 5 at', round(s.at(5), 3), 'LUFS', round(m.lufs(mix), 1), 'peak', round(m.true_peak(mix), 1))
    for name, x, peak in (('last_breath', last_breath(), -4), ('final_slash', final_slash(), -1.5)):
        x = x / np.abs(x).max() * db(peak)
        m.write(name, x)
        h = SR // 2
        print(name, [round(20 * np.log10(np.sqrt((x[i:i + h] ** 2).mean()) + 1e-9)) for i in range(0, len(x), h)])
