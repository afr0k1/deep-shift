"""Reauthor contact loops from two verified CC0 pneumatic hammer recordings.
Usage: python tools/build_drill_contact_v218.py /path/to/recordings game/audio/field
Input 271662.mp3 is HonorHunter's close jackhammer; 639019.mp3 is Felix
Blume's rock perforator recorded inside an underground mine. No original-game
waveform, cinematic audio, oscillator, or synthetic whine is used.
"""
from pathlib import Path
import sys, subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile
RATE=22050
src,out=map(Path,sys.argv[1:3])
def load(name):
 return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(src/name),'-vn','-ac','1','-ar',str(RATE),'-f','f32le','-']),np.float32).astype(float)
near=load('271662.mp3');deep=load('639019.mp3')
def at(x,start,speed,n):
 return np.interp(start*RATE+np.arange(n)*speed,np.arange(len(x)),x)
def band(x,lo,hi):
 y=signal.sosfiltfilt(signal.butter(4,[lo,hi],btype='bandpass',fs=RATE,output='sos'),x)
 return y/(np.sqrt(np.mean(y*y))+1e-10)
def rms(y):return np.sqrt(np.mean(y*y))
def stats(y):
 f,p=signal.welch(y,RATE,nperseg=2048)
 b=[round(100*p[(f>=a)&(f<c)].sum()/p.sum(),1) for a,c in [(0,100),(100,300),(300,900),(900,1800),(1800,3500),(3500,10000)]]
 e=np.sqrt(np.mean(y[:len(y)//110*110].reshape(-1,110)**2,axis=1)); ef,ep=signal.welch(e-e.mean(),RATE/110,nperseg=min(512,len(e))); mask=(ef>7)&(ef<55)
 return {'rms':round(rms(y),4),'peak':round(float(abs(y).max()),4),'centroid':round(float((f*p).sum()/p.sum())),'bands_pct':b,'stroke_hz':round(float(ef[mask][np.argmax(ep[mask])]),1)}
# A distinct close mechanical hammer per family, combined with actual mine
# resonance. The midrange carries the individual blows, not just motor rumble.
# Retiming keeps the impulse shape intact; small organic pressure variations
# preserve realistic movement without periodically muting the whole sound.
profiles={
 'contact':(12.1,.78,15.2,.51,(.31,.67,.34,.19),.086,.30,2850),
 'hard':(1.0,.87,22.0,.54,(.28,.72,.44,.17),.095,.32,3300),
 'heavy':(15.2,.56,29.3,.40,(.58,.65,.25,.25),.105,.34,2200),
}
for kind,(ns,nrate,ds,drate,weights,target,peak,top) in profiles.items():
 if len(sys.argv)>3 and kind not in sys.argv[3:]:continue
 # A standard opening loose wall lasts ~8 s: the hand tool must not replay
 # its entire performance mid-wall. Take a longer passage, not a tiled loop.
 n=round(RATE*(12.0 if kind=="contact" else 5.0));xf=round(RATE*.27);l=n+xf
 a=at(near,ns,nrate,l);b=at(deep,ds,drate,l)
 # Low-body, hard mechanical blow, short gritty edge, natural cave resonance.
 parts=[band(b,70,260),band(a,285,950),band(a,950,top),band(b,240,1000)]
 y=sum(w*p for w,p in zip(weights,parts))
 # Slightly more body on every natural transient from the close microphone.
 # No synthetic repeated click or sine. Short envelope obtained from the sound itself.
 attacks=np.sqrt(np.maximum(0,signal.sosfiltfilt(signal.butter(2,42,fs=RATE,output='sos'),parts[1]**2)))
 attacks=np.clip(attacks/np.percentile(attacks,90),0,1.3)
 y*=.79+.30*attacks
 # Preserve smoothly varying mechanical pressure, avoiding one static timbre.
 time=np.arange(l)/RATE;pressure=.93+.06*np.cos(2*np.pi*time/2.5+.7)+.035*np.cos(2*np.pi*time/1.43+1.4)
 y*=pressure
 w=.5-.5*np.cos(np.linspace(0,np.pi,xf));y=np.r_[y[n:n+xf]*(1-w)+y[:xf]*w,y[xf:n]]
 wrapped=np.r_[y[-(RATE//2):],y,y[:RATE//2]]
 y=signal.sosfiltfilt(signal.butter(3,[66,top],btype='bandpass',fs=RATE,output='sos'),wrapped)[RATE//2:RATE//2+n]
 # Headroom and gently compressed transients; no normalization to full scale.
 y=np.tanh(y/(np.percentile(abs(y),98)+1e-10)*.93)
 y*=target/rms(y)
 if abs(y).max()>peak:y*=peak/abs(y).max()
 pcm=np.rint(y*32767).astype(np.int16)
 print(kind,stats(y),'loop_seam',round(abs(float(y[-1]-y[0])),5),'p99_step',round(float(np.percentile(abs(np.diff(y)),99)),5))
 wavfile.write(out/f'drill_{kind}_loop.wav',RATE,np.r_[pcm,pcm[:2]])
