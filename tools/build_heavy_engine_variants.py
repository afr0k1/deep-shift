"""Reconstruct distinct heavy-vehicle engine timbres using credited CC0 foley.
Input and output are the game's existing field directory. No retail audio."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile
import sys
root=Path(sys.argv[1])
rate=22050; size=5*rate; xf=round(.32*rate)
def read_loop(name):
    r,y=wavfile.read(root/(name+'.wav')); assert r==rate and y.dtype==np.int16
    assert np.array_equal(y[:2],y[-2:])
    return y[:-2].astype(float)/32767
def section(y,offset,speed,n):
    x=(offset*rate+np.arange(n)*speed)%len(y)
    return np.interp(x,np.arange(len(y)+1),np.r_[y,y[0]])
def band(y,lo,hi):
    a=signal.sosfiltfilt(signal.butter(3,[lo,hi],fs=rate,btype='bandpass',output='sos'),y)
    return a/max(np.sqrt(np.mean(a*a)),1e-8)
def close(y):
    f=.5-.5*np.cos(np.linspace(0,np.pi,xf))
    y=np.r_[y[size:size+xf]*(1-f)+y[:xf]*f,y[xf:size]]
    # Periodic EQ avoids transient padding at the loop boundary.
    y=signal.sosfiltfilt(signal.butter(2,[38,1550],fs=rate,btype='bandpass',output='sos'),np.r_[y[-rate:],y,y[:rate]])[rate:-rate]
    y=np.tanh(y/(np.percentile(abs(y),98)+1e-9)*.80)
    y*=.076/max(np.sqrt(np.mean(y*y)),1e-8)
    y*=min(1.,.25/max(abs(y).max(),1e-8))
    return y
heavy=read_loop('engine_heavy_loop')
hoist=read_loop('workshop_hoist_loop')
for name in ['walker','crusher']:
    if name=='walker':
        # Lower rotating pump and uneven loaded mechanical gear texture.
        # Do not synthesize arbitrary sharp rhythmic pulses: the real
        # walking leg placements are separate event-based foley.
        a=section(heavy,1.05,.86,size+xf)
        b=section(hoist,.55,.69,size+xf)
        y=.62*band(a,54,300)+.36*band(b,110,720)+.12*band(a,320,1080)
    else:
        # Distinguishable low diesel / rotating cylinder load.
        a=section(heavy,2.14,.72,size+xf)
        b=section(heavy,.32,1.03,size+xf)
        y=.84*band(a,38,235)+.18*band(b,235,780)+.10*band(a,420,1200)
    y=close(y)
    pcm=np.rint(y*32767).astype(np.int16)
    wavfile.write(root/f'engine_{name}_loop.wav',rate,np.r_[pcm,pcm[:2]])
    f,p=signal.welch(y,rate,nperseg=2048)
    print(name,'rms',round(np.sqrt(np.mean(y*y)),4),'peak',round(abs(y).max(),4),'centroid',round(float((f*p).sum()/p.sum())),'seam',round(abs(y[-1]-y[0]),5))
# Footfall: low weight of a real recorded rubble step + a subdued mechanical
# cargo settling sound. This is emitted only by a real planted grinder leg.
_,rough=wavfile.read(root/'boot_rubble.wav'); _,lock=wavfile.read(root/'workshop_lock.wav')
r=rough.astype(float)/32767; l=lock.astype(float)/32767
n=round(rate*.32); out=np.zeros(n)
a=band(np.interp(np.arange(round(len(r)/.72))*.72,np.arange(len(r)),r),44,700)
b=band(np.interp(np.arange(round(len(l)/.80))*.80,np.arange(len(l)),l),110,960)
out[:min(n,len(a))]+=.79*a[:n]
offset=round(.027*rate);out[offset:offset+min(n-offset,len(b))]+=.21*b[:n-offset]
t=np.arange(n)/rate
out*=np.minimum(1,t/.012)*np.minimum(1,(n-1-np.arange(n))/(.065*rate))
out=np.tanh(out/(np.percentile(abs(out),97)+1e-9)*.75)
out*=.24/max(abs(out).max(),1e-8);out[0]=out[-1]=0
wavfile.write(root/'walker_foot.wav',rate,np.rint(out*32767).astype(np.int16))
print('foot rms',round(np.sqrt(np.mean(out*out)),4),'peak',round(abs(out).max(),4))
