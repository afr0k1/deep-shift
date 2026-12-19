"""Reproducibly prepare CC0 maintenance and load/transport Foley (see docs/FIELD_AUDIO.md).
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

# True recorded machinery, safely gain limited and seam guarded.
loop("workshop_hoist_loop",869543,4.0,4.5,65,2600,.24,.18)
loop("recharge_hum_loop",496210,1.1,3.8,45,1650,.18,.18)
step("workshop_lock",212941,3.0,.62,70,2600,.25)
step("fuel_insert",869543,13.2,.35,110,2100,.18)
step("truck_dump",212941,5.1,.85,55,2250,.30)
step("dock_load",683806,1.5,.65,65,2500,.22)
step("dock_unload",683806,7.3,.76,65,2300,.23)
# Fictional crystal/electrical pulses, not recordings of real equipment.
def effect(name,seconds,peak,freq,sweep,noise_amount):
    t=np.arange(int(RATE*seconds))/RATE
    rng=np.random.default_rng(411)
    grit=band(rng.standard_normal(len(t)),110,2500)
    ph=2*np.pi*(freq*t+sweep*t*t)
    env=np.sin(np.pi*t/seconds)**1.5*np.exp(-1.6*t)
    y=(np.sin(ph)+.25*np.sin(2*ph)+noise_amount*grit)*env
    data=np.rint(y/max(abs(y))*peak*32767).astype(np.int16)
    data[0]=data[-1]=0
    wavfile.write(out/f"{name}.wav",RATE,data)
effect("recharge_ready",.48,.20,245,145,.08)
effect("crystal_depleted",.55,.16,220,-110,.10)
effect("mining_pulse_station",.49,.34,187,-112,.28)
effect("mining_pulse_mobile",.39,.29,255,-155,.30)
