"""Make listening checks for the three synchronized tracks and twenty-three original cues."""
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

root = Path(__file__).resolve().parents[1]
audio = root/'assets/audio'
build = root/'build'
build.mkdir(exist_ok=True)


def load(path, rate):
    sr, x = wavfile.read(path)
    assert sr == rate and x.dtype == np.int16
    assert abs(x.astype(float)).max() < 31700 and np.any(x)
    return x.astype(float)


def clip(path, rate, samples):
    wavfile.write(build/path, rate, np.rint(samples).clip(-32767,32767).astype('<i2'))


bgm = load(audio/'night_lab_bgm.wav',48000)
second = load(audio/'dual_core.wav',48000)
finale = load(audio/'overclock.wav',48000)
assert bgm.shape == second.shape == finale.shape == (2457600,2)
stems = root/'.godot/bell-stems'
if stems.is_dir():
    parts = [load(stems/(name+'.wav'),48000) for name in ('kit','guitars','theme','bell_keys','electric_bass')]
    assert np.max(abs(sum(parts)-bgm)) <= 3
    assert np.array_equal(load(stems/'overclock.wav',48000), finale)
for a in [bgm, second, second + 0.5*finale, bgm + 0.5*finale]:
    rms = np.sqrt(np.mean(a*a,axis=0))
    seam = np.max(abs(a[-1]-a[0]))
    print('stereo RMS',rms.round(1),'peak',abs(a).max(),'loop delta',seam)
    assert abs(a).max() < 30600 and .85 < rms[0]/rms[1] < 1.15
    assert seam < np.percentile(abs(np.diff(a,axis=0)),99.9)
timeline = np.arange(len(bgm))[:,None]/48000
fade = np.clip((timeline - 16)*2,0,1)
clip('after-the-last-bell.wav',48000,bgm*(1-fade)+second*fade+.5*finale*np.clip((timeline-35.2)*2,0,1))
cues = []
for k in 'warning beam pulse fall lock_on rush cut swing swing_2 swing_3 strike strike_2 strike_3 hit packet parry typing compile fix burst override clear retry'.split():
    a = load(audio/(k+'.wav'),44100)
    assert a.ndim == 1 and abs(a[-1])<4 and abs(a[0])<4
    cues.extend((a, np.zeros(8000)))
clip('cue-check.wav',44100,np.concatenate(cues))
clip('loop-check.wav',48000,np.concatenate([np.vstack([x[-48000:],x[:48000]]) for x in (bgm,second,finale)]))
print('PASS 23 FX and all synchronized arrangements')
