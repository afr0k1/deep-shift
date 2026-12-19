"""Derive distinct vehicle drill timbres from our credited CC0 v218 recordings."""
from pathlib import Path
import sys
import numpy as np
from scipy import signal
from scipy.io import wavfile

root = Path(sys.argv[1])
rate = 22050
size = 5 * rate

def source(name):
    sr, samples = wavfile.read(root / f"drill_{name}_loop.wav")
    assert sr == rate and samples.dtype == np.int16 and samples.shape == (size + 2,)
    return samples[:size].astype(float) / 32767

def section(samples, begin, speed, count):
    pos = (begin * rate + np.arange(count) * speed) % size
    return np.interp(pos, np.arange(size+1), np.r_[samples, samples[0]])

def band(src, lo, hi):
    data = signal.sosfiltfilt(signal.butter(3, [lo, hi], btype="bandpass", fs=rate, output="sos"), src)
    return data / max(np.sqrt(np.mean(data * data)), 1e-8)

heavy = source("heavy")
dense = source("hard")
contact = source("contact")
xf = int(rate*.32)
for name, lo, hi, speed, body, teeth, target, tail_secs in [
    ("walker", 78, 1950, .68, .69, .31, .092, .43),
    ("crusher", 82, 2600, 1.10, .45, .55, .103, .49),
]:
    a = section(heavy, 1.28 if name == "walker" else 2.44, speed, size+xf)
    b = section(dense if name=="crusher" else contact, .74 if name=="walker" else 3.19, speed*.96, size+xf)
    frame = body*band(a,lo,530) + teeth*band(b,360,hi) + .21*band(a,205,1250)
    # The pressure envelope follows actual recorded attack energy, rather
    # than a generated click pattern. The source is not peaked or railed.
    env = np.sqrt(np.maximum(0,signal.sosfiltfilt(signal.butter(2,32,fs=rate,output='sos'),a*a)))
    frame *= .80+.23*np.clip(env/np.percentile(env,88),0,1.4)
    fade = .5-.5*np.cos(np.linspace(0,np.pi,xf))
    y = np.r_[frame[size:size+xf]*(1-fade)+frame[:xf]*fade,frame[xf:size]]
    # Calculate the periodic EQ without non-circular zero padding.
    y = signal.sosfiltfilt(signal.butter(2,[lo,hi],btype="bandpass",fs=rate,output="sos"),np.r_[y[-rate:],y,y[:rate]])[rate:-rate]
    y = np.tanh(y/(np.percentile(abs(y),98)+1e-9)*.95)
    y *= target / np.sqrt(np.mean(y*y))
    if abs(y).max()>.34:
        y *= .34/abs(y).max()
    pcm=np.rint(y*32767).astype(np.int16)
    wavfile.write(root/f"drill_{name}_loop.wav",rate,np.r_[pcm,pcm[:2]])
    n=round(rate*tail_secs)
    t=np.linspace(0,1,n)
    step=.28+.72*(1-t)**1.4
    tail=np.interp(rate*.4+np.cumsum(step),np.arange(len(y)),y)
    tail=signal.sosfiltfilt(signal.butter(2,[75,hi*.78],btype="bandpass",fs=rate,output="sos"),tail)
    tail*=.23/max(abs(tail).max(),1e-8)*np.minimum(1,t/.09)**1.35*(1-t)**1.55
    tail[0]=tail[-1]=0.
    wavfile.write(root/f"drill_{name}_release.wav",rate,np.rint(tail*32767).astype(np.int16))
    f,p=signal.welch(y,rate,nperseg=2048)
    env=np.sqrt(np.mean(y[:(size//110)*110].reshape(-1,110)**2,axis=1))
    ef,ep=signal.welch(env-env.mean(),rate/110,nperseg=512)
    region=(ef>7)&(ef<55)
    print(name,"rms",round(np.sqrt(np.mean(y*y)),4),"peak",round(abs(y).max(),4),
          "centroid",round((f*p).sum()/p.sum()),"attack_hz",round(ef[region][np.argmax(ep[region])],1),
          "seam",round(abs(y[0]-y[-1]),5),"tail_peak",round(abs(tail).max(),4))
