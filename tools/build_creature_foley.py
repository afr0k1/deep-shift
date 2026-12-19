"""Reproducibly prepare CC0 creature and meal Foley (see docs/FIELD_AUDIO.md).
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

# Distinct source texture, no game recordings.
loop("slug_slide_loop",583831,.3,3.8,65,1550,.16,.18)
loop("bat_flight_loop",546823,2.1,3.2,110,3300,.16,.14)
step("monster_roar",621005,.15,1.35,55,1800,.36)
step("rock_monster_step",354094,1.3,.55,48,1500,.32)
step("ice_monster_step",354094,4.0,.45,110,2650,.25)
step("lava_monster_step",354094,8.2,.56,45,950,.31)
step("monster_crunch",354094,10.4,.65,85,3100,.30)
step("slug_drain",583831,2.1,.65,55,1400,.28)
step("slug_emerge",583831,.6,.67,70,2000,.24)
step("bat_scare",546823,1.0,.43,150,3600,.23)
step("miner_bite",235905,.02,.72,100,3800,.21)
step("miner_chew",235905,1.05,.48,100,3000,.15)
step("spider_slip",583831,4.3,.36,120,1900,.17)
# Authored sonic repellent/freeze/fence arcs are short, rounded, not looping.
def effect(name,seconds,peak,kind):
    t=np.arange(int(seconds*RATE))/RATE
    rng=np.random.default_rng(202)
    noise=band(rng.standard_normal(len(t)),90,2400)
    if kind=="sonic":
        ph=2*np.pi*(122*t+110*t*t-80*t*t*t)
        x=(np.sin(ph)+.25*np.sin(2*ph))*(.8+.2*np.sin(2*np.pi*20*t))+.1*noise
    elif kind=="freeze":
        ph=2*np.pi*(600*t-210*t*t)
        x=.30*np.sin(ph)+.75*noise
    else:
        ph=2*np.pi*(190*t+250*t*t)
        x=.4*np.sin(ph)+.9*noise
    env=np.sin(np.pi*t/seconds)**1.5*np.exp(-1.9*t)
    data=np.rint(x*env/max(abs(x*env))*peak*32767).astype(np.int16)
    data[0]=data[-1]=0
    wavfile.write(out/f"{name}.wav",RATE,data)
effect("sonic_pulse",.77,.35,"sonic")
effect("freeze_burst",.48,.21,"freeze")
effect("fence_shock",.4,.25,"fence")
