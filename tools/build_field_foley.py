"""Reproducibly prepare CC0 field-recording excerpts (see docs/FIELD_AUDIO.md).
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
# Real jackhammer motor and gritty impact recordings, not an oscillator hiss.
# One handheld sound, altered for dense stone; real larger jackhammer for rigs.
loop("drill_contact_loop",453393,.60,5.0,95,3900,.30,.22)
loop("drill_hard_loop",573626,9.0,5.0,120,4200,.32,.23)
loop("drill_heavy_loop",573626,1.0,5.0,65,2150,.34,.23)
loop("engine_light_loop",186935,.20,3.8,62,2200,.23,.15)
loop("engine_heavy_loop",187564,1.0,5.0,38,1600,.25,.20)
loop("engine_water_loop",609616,.13,2.7,85,2900,.23,.13)
loop("engine_air_loop",453477,4.0,4.5,65,2800,.20,.24)
# Surface-specific recordings with several actual steps, not pitched copies.
for j,(ground,road,rubble) in enumerate(zip([.00,.69,2.01],[.00,.70,3.01],[.085,.795,1.48])):
    suffix="" if j==0 else f"_{j}"
    step("boot_ground"+suffix,816017,ground,.20,80,3300,.23)
    step("boot_road"+suffix,816018,road,.19,100,4300,.22)
    step("boot_rubble"+suffix,521588,rubble,.20,75,5100,.24)
# The existing impact event cues now use real stone breaks and rolling debris.
step("dig",755522,.07,.32,75,4000,.34)
step("drill",755522,1.02,.72,55,3500,.38)
step("wall_release",389303,.13,.78,48,4200,.37)
step("cave_in",389303,1.25,1.86,32,3900,.45)
# Material pickup and placement have short, damped, distinct textures.
step("pickup_ore",424169,1.02,.28,110,3700,.19)
step("deposit_ore",488660,1.46,.32,70,3800,.27)
step("pickup_crystal",745291,.00,.25,160,4800,.16)
step("deposit_crystal",745291,.00,.35,95,5800,.26)
