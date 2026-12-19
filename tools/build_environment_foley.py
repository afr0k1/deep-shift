"""Reproducibly prepare CC0 building and cavern field recordings (see docs/FIELD_AUDIO.md).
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

# Distinct, softly equalized industrial and natural soundscapes.
loop("base_power_loop",453444,2.0,4.0,40,1200,.18,.20)
loop("base_air_loop",546174,.10,1.3,65,2600,.17,.12)
loop("base_refinery_loop",464647,2.9,4.0,75,3000,.23,.22)
loop("base_scan_loop",452768,3.0,4.0,42,1700,.16,.24)
loop("cavern_water_loop",552485,4.0,5.0,70,4200,.21,.32)
loop("cavern_lava_loop",456806,2.0,5.0,38,2700,.20,.30)
