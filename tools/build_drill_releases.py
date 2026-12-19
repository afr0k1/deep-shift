"""Generate new drill spin-down sounds from our own CC0 field-loop derivatives.
No retail audio is used. Retain the actual recorded mechanical texture,
slow the sample playback, and let it die naturally rather than cutting.
Usage: python tools/build_drill_releases.py game/audio/field
"""
from pathlib import Path
import sys
import numpy as np
from scipy.io import wavfile
from scipy import signal

root=Path(sys.argv[1])
for family,length,end_speed,peak,lowpass in [
    ('contact',.32,.40,.19,2800),
    ('hard',.38,.36,.21,3300),
    ('heavy',.47,.28,.23,1900),
]:
    rate,raw=wavfile.read(root/f'drill_{family}_loop.wav')
    assert rate==22050 and raw.dtype==np.int16 and raw.ndim==1
    n=round(rate*length)
    t=np.arange(n)/max(n-1,1)
    # Integrate a decreasing rate so the recorded blows slow and separate.
    speed=end_speed+(1-end_speed)*(1-t)**1.35
    sample_index=round(.37*rate)+np.cumsum(speed)
    x=np.interp(sample_index,np.arange(len(raw)),raw.astype(float)/32768.)
    x=signal.sosfiltfilt(signal.butter(2,[65,lowpass],btype='bandpass',fs=rate,output='sos'),x)
    x=x/(np.max(np.abs(x))+1e-8)*peak
    envelope=(1-t)**1.55*np.minimum(1,t/.045)**1.5
    x=x*envelope
    x[0]=x[-1]=0.
    result=np.round(x*32767).astype(np.int16)
    wavfile.write(root/f'drill_{family}_release.wav',rate,result)
    print(f'{family}: {n/rate:.3f}s peak={np.max(abs(result))/32767:.4f} rms={np.sqrt(np.mean((result.astype(float)/32767)**2)):.4f}')
