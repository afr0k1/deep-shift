"""Produce two miner contact cues from already credited CC0 foley, not retail audio."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

FIELD = Path(__file__).resolve().parents[1] / "game/audio/field"
RATE = 22050

def clip(name, duration, low, high):
    rate, pcm = wavfile.read(FIELD / (name + ".wav"))
    assert rate == RATE and pcm.ndim == 1
    x = signal.sosfiltfilt(signal.butter(3, [low, high], btype="bandpass", fs=RATE, output="sos"), pcm.astype(float) / 32768)
    length = round(duration * RATE)
    energy = signal.fftconvolve(x*x, np.ones(round(RATE*.022)), mode="same")
    k = np.argmax(energy[:len(x)-length])
    start = max(0, k-round(RATE*.012))
    y = x[start:start+length]
    time = np.arange(len(y))/RATE
    y *= (1-np.exp(-time*410))*np.clip((duration-time)/.055,0,1)**1.5
    return y / max(np.max(abs(y)),1e-8)

def cue(name, duration, peak, layers):
    y = np.zeros(round(RATE*duration))
    for src, span, low, high, offset, gain in layers:
        start = round(offset*RATE)
        x = clip(src,span,low,high)
        y[start:start+len(x)] += gain*x
    t = np.arange(len(y))/RATE
    y *= np.clip((duration-t)/.034,0,1)
    y *= peak / max(abs(y))
    pcm = np.rint(y*32767).astype(np.int16)
    pcm[0] = pcm[-1] = 0
    wavfile.write(FIELD / (name+".wav"),RATE,pcm)
    print(name, "peak", max(abs(pcm))/32767, "RMS", np.sqrt(np.mean((pcm.astype(float)/32767)**2)))

cue("miner_toss",.24,.23,[
    ("rock_monster_step",.19,68,950,0,.49),
    ("boot_rubble_1",.18,580,3450,.025,.75),
])
cue("miner_landing",.31,.30,[
    ("rock_monster_step",.25,44,890,0,.92),
    ("boot_rubble_2",.21,225,3700,.012,.49),
    ("wall_release",.19,470,3120,.074,.16),
])
