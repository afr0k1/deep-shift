"""One physical pavement stamp from already credited CC0 Foley derivatives.
No retail audio. Run from source root; attribution in docs/FIELD_AUDIO.md.
"""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[1] / "game/audio/field"
RATE = 22050

def transient(name, duration, low, high):
    rate, pcm = wavfile.read(ROOT / (name + ".wav"))
    assert rate == RATE and pcm.ndim == 1
    x = signal.sosfiltfilt(signal.butter(3, [low, high], btype="bandpass", fs=RATE, output="sos"), pcm.astype(float) / 32768)
    length = round(duration * RATE)
    energy = signal.fftconvolve(x*x, np.ones(round(RATE*.028)), mode="same")
    k = np.argmax(energy[:len(x)-length])
    start = max(0, k-round(RATE*.014))
    y = x[start:start+length]
    t = np.arange(len(y))/RATE
    y *= (1-np.exp(-t*380))*np.clip((duration-t)/.11,0,1)**1.5
    return y / max(np.max(abs(y)),1e-8)

duration=.51
y = np.zeros(round(RATE*duration))
def layer(x, offset, gain):
    n=round(offset*RATE)
    y[n:n+len(x)]+=x*gain
# Dense stone foot contact, sharp fractured paver and a short metal rattle.
layer(transient("rock_monster_step", .33, 40, 1450),0,.76)
layer(transient("wall_release", .40, 180, 3950),.018,.43)
layer(transient("truck_dump", .31, 95, 2350),.045,.24)
t=np.arange(len(y))/RATE
ramp=(1-np.exp(-t*250))*np.clip((duration-t)/.065,0,1)
y-=np.mean(y)*ramp
y*=ramp
y*=.32/max(abs(y))
pcm=np.rint(y*32767).astype(np.int16);pcm[0]=pcm[-1]=0
wavfile.write(ROOT/"road_stamp.wav",RATE,pcm)
print("road stamp peak",max(abs(pcm))/32767,"RMS",np.sqrt(np.mean((pcm.astype(float)/32767)**2)),"duration",len(pcm)/RATE)
