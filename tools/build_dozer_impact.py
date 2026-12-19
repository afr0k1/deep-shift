"""A short bucket impact from two already credited CC0 recording derivatives.
No retail audio is used; see docs/FIELD_AUDIO.md. Runs from the project root.
"""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[1] / "game/audio/field"
RATE=22050

def get_slice(name, duration, low, high):
    rate, pcm=wavfile.read(ROOT/(name+".wav"))
    assert rate==RATE and pcm.ndim==1
    x=signal.sosfiltfilt(signal.butter(3,[low,high],btype="bandpass",fs=RATE,output="sos"),pcm.astype(float)/32768)
    n=round(rate*duration)
    # Select a strong contiguous actual transient, not an arbitrary sine beep.
    energy=signal.fftconvolve(x*x,np.ones(round(rate*.035))/round(rate*.035),mode="same")
    k=int(np.argmax(energy[round(rate*.05):len(x)-n-round(rate*.05)])+round(rate*.05))
    start=max(0,k-round(rate*.018))
    z=x[start:start+n].copy()
    z/=max(np.max(abs(z)),1e-8)
    return z

n=round(RATE*.23)
rock=get_slice("dozer_scoop_loop",.23,55,1350)
lock=get_slice("truck_dump",.15,65,950)
t=np.arange(n)/RATE
# Heavier dull load followed by a shorter hydraulic metal/stone rattle.
y=rock*.64
y[:len(lock)]+=.28*lock
y+=.17*np.sin(2*np.pi*71*t)*np.exp(-t*36)*(1-np.exp(-t*180))
attack=1-np.exp(-t*260)
release=np.clip((.23-t)/.10,0,1)**1.4
y*=attack*release*np.exp(-t*5)
y-=np.mean(y)*attack*release
y*=.22/max(abs(y))
pcm=np.rint(y*32767).astype(np.int16);pcm[0]=pcm[-1]=0
wavfile.write(ROOT/"dozer_settle.wav",RATE,pcm)
print("dozer_settle duration",len(pcm)/RATE,"peak",max(abs(pcm))/32767,"RMS",np.sqrt(np.mean((pcm.astype(float)/32767)**2)))
