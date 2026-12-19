"""Reproducibly prepare CC0 working-tool field recordings (see docs/FIELD_AUDIO.md).
Pass a directory with the source IDs named <id>.mp3 and output directory.
No game assets are used. The recorded waveform is retained rather than a tone."""
import sys, subprocess
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE=22050
src,out=map(Path,sys.argv[1:3])
out.mkdir(parents=True,exist_ok=True)
def read(id):
    return np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(src/f"{id}.mp3"),"-ac","1","-ar",str(RATE),"-f","f32le","-"]),dtype=np.float32).astype(float)
def band(x, lo, hi):
    return signal.sosfiltfilt(signal.butter(3,[lo,hi],btype="bandpass",fs=RATE,output="sos"),x)
def pcm(x, peak):
    x=x-np.mean(x)
    # Gentle compression retains actual texture but provides mix headroom.
    x=np.tanh(x/(np.percentile(abs(x),97)+1e-8)*.72)
    x=x*peak/max(np.max(abs(x)),1e-8)
    return np.rint(x*32767).astype(np.int16)
def loop(name,id,start,length,lo,hi,peak,xf=.13):
    x=band(read(id),lo,hi)
    a=int(RATE*start); n=int(RATE*length); k=int(RATE*xf)
    y=x[a:a+n+k].copy()
    assert len(y)==n+k,(name,len(y),n+k)
    w=.5-.5*np.cos(np.linspace(0,np.pi,k))
    z=np.r_[y[n:n+k]*(1-w)+y[:k]*w,y[k:n]]
    data=pcm(z,peak)
    print(name,len(data)/RATE, np.std(data)/32767, np.max(abs(data))/32767, 'seam',abs(int(data[-1])-int(data[0]))/32767)
    # Two continuation samples guard the Godot PCM loop resampler.
    wavfile.write(out/f"{name}.wav",RATE,np.r_[data,data[:2]])
def step(name,id,start,length,lo,hi,peak):
    x=band(read(id),lo,hi)
    y=x[int(RATE*start):int(RATE*(start+length))].copy()
    y=pcm(y,peak).astype(float)
    attack=int(RATE*.004); release=int(RATE*.045)
    y[:attack]*=np.linspace(0,1,attack)**1.5
    y[-release:]*=np.linspace(1,0,release)**1.5
    y[0]=y[-1]=0
    wavfile.write(out/f"{name}.wav",RATE,np.rint(y).astype(np.int16))

# Real recorded tool motions, with distinctly weighted low-end for the loader.
loop("shovel_work_loop",558413,1.0,3.8,90,3800,.27,.12)
loop("wall_hammer_loop",588259,.3,2.1,100,2700,.23,.10)
loop("repair_ratchet_loop",566049,.55,2.6,110,3200,.22,.11)
loop("dozer_scoop_loop",703165,.5,2.6,48,1850,.29,.12)
step("shovel_release",558413,5.1,.42,90,3600,.18)
# Authored nonrepeating alert: low, damped two-note horn, not a sharp UI beep.
t=np.arange(int(RATE*.78))/RATE
phase=2*np.pi*(275*t+18*t*t)
envelope=np.sin(np.pi*np.clip(t/.78,0,1))**1.6
horn=(np.sin(phase)+.27*np.sin(phase*2)+.08*np.sin(phase*3))*envelope*(.83+.17*np.sin(2*np.pi*3.1*t))
horn=horn/max(abs(horn))*.19
data=np.rint(horn*32767).astype(np.int16); data[0]=data[-1]=0
wavfile.write(out/"defense_warning.wav", RATE,data)
# A short physical cracking warning (the metal stress motion is an analogy,
# transformed from separately licensed shovel recording, not retail audio).
x=band(read(703165),70,1050)
y=pcm(x[int(1.0*RATE):int(1.65*RATE)],.16).astype(float)
y*=np.sin(np.pi*np.linspace(0,1,len(y)))**1.4
y[0]=y[-1]=0
wavfile.write(out/"rock_warning.wav",RATE,np.rint(y).astype(np.int16))
