"""CC0 action Foley edit script; source IDs and attribution in FIELD_AUDIO.md."""
import sys,subprocess
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile
RATE=22050
src,out=map(Path,sys.argv[1:3])
out.mkdir(parents=True,exist_ok=True)
def read(id):
    return np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(src/f"{id}.mp3"),"-ac","1","-ar",str(RATE),"-f","f32le","-"]),dtype=np.float32).astype(float)
def clip(id,start,length,lo,hi):
    x=read(id)
    x=signal.sosfiltfilt(signal.butter(3,[lo,hi],btype="bandpass",fs=RATE,output="sos"),x)
    y=x[int(RATE*start):int(RATE*(start+length))].copy()
    y=y-np.mean(y)
    return y/max(1e-8,np.max(abs(y)))
def mix(name,length,peak,parts,attack=.003,release=.025):
    y=np.zeros(round(length*RATE))
    for (a,x,weight) in parts:
        pos=round(a*RATE); n=min(len(x),len(y)-pos)
        if n>0:y[pos:pos+n]+=x[:n]*weight
    a=max(2,round(attack*RATE));b=max(2,round(release*RATE))
    y[:a]*=np.linspace(0,1,a)
    y[-b:]*=np.linspace(1,0,b)**2
    y[0]=y[-1]=0
    y=y*peak/max(np.max(abs(y)),1e-8)
    wavfile.write(out/f"{name}.wav",RATE,np.rint(y*32767).astype(np.int16))
brick=clip(233640,0,.222,85,2000)
click=clip(233652,0,.014,150,2600)
double=clip(233657,0,.045,130,2200)
latch=clip(815493,.06,.30,75,1700)
stone=clip(488660,1.46,.30,70,2000)
glass=clip(745291,0,.30,100,2600)
field=clip(453390,.3,1.05,65,2300)
# Actual material sounds with short weight and tolerable transients.
mix("construction_ore",.29,.17,[(.008,stone,.83),(.07,brick,.28)])
mix("construction_stud",.24,.16,[(.006,double,.72),(.035,brick,.47)])
mix("construction_crystal",.30,.16,[(.005,glass,.72),(.031,brick,.23)])
mix("construction_complete",.46,.20,[(.005,latch,.65),(.11,brick,.42),(.18,double,.51)])
# Designed energy field: shaped arrival, reversed/distinct lower departure.
arr=field.copy(); arr*=np.sin(np.linspace(0,np.pi,len(arr)))**1.3
mix("reinforcement_arrive",.79,.21,[(0,signal.resample(arr,round(.79*RATE)),.94),(.53,brick,.13)],.045,.11)
mix("teleport_vehicle",1.01,.24,[(0,arr,.95),(.71,brick,.20)],.045,.14)
departure=signal.resample(field[::-1],round(.68*RATE)); departure*=np.sin(np.linspace(0,np.pi,len(departure)))**1.45
mix("teleport_depart",.72,.19,[(.015,departure,.9)],.06,.12)
# UI clicks are short, lower than real mechanical Foley, with no hover ping.
mix("ui_button",.10,.10,[(.008,click,.85),(.016,brick,.12)])
mix("ui_select",.13,.105,[(.006,double,.83)],.002,.015)
mix("ui_order",.16,.13,[(.006,latch,.72),(.018,click,.15)])
disc=signal.resample(arr,round(.27*RATE))
mix("ui_discovery",.30,.10,[(0,disc,.75)],.02,.06)
