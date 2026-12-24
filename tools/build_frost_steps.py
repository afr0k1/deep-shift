"""Rebuild six CC0-derived boot contacts. Requires local previews, FFmpeg, NumPy, SciPy.
See docs/FIELD_AUDIO.md for provenance. Usage: python tools/build_frost_steps.py /path/to/MP3s
"""
import hashlib
from pathlib import Path
import subprocess
import sys
import wave
import numpy as np
from scipy.signal import butter, sosfilt

RATE=22050
INPUT=Path(sys.argv[1])
OUTPUT=Path(__file__).resolve().parents[1]/'game/audio/field'
for ident,digest,name,takes,seconds,high,peak in [
    ('611277','9b36865a7e69f5d2cab94102a36ac2f66a6b16dee8727dfe58c75f9d49154dd5','boot_frost',(.456,2.112,3.825),.21,3900,.175),
    ('416939','a6c036eee11f6ebda02b81be63927953bffccb09ef377dde6c4b54b01864a3bb','boot_ice_rubble',(3.904,7.105,11.878),.24,4700,.190)
]:
    src=INPUT/(ident+'.mp3')
    if hashlib.sha256(src.read_bytes()).hexdigest()!=digest:
        raise ValueError(f'Source checksum mismatch: {src}')
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(src),'-vn','-ar',str(RATE),'-ac','1','-f','s16le','-'])
    signal=np.frombuffer(raw,'<i2').astype(float)/32768.
    filtered=sosfilt(butter(3,[90,high],btype='bandpass',fs=RATE,output='sos'),signal)
    for i,start in enumerate(takes):
        x=filtered[round(start*RATE):round(start*RATE)+round(seconds*RATE)].copy()
        n=round(.005*RATE);x[:n]*=np.sin(np.linspace(0,np.pi/2,n))**2
        n=round(.045*RATE);x[-n:]*=np.cos(np.linspace(0,np.pi/2,n))**2
        x*=min(peak/max(abs(x)),.038/(np.mean(x*x)**.5))
        suffix='' if i==0 else f'_{i}'
        with wave.open(str(OUTPUT/(name+suffix+'.wav')),'wb') as out:
            out.setparams((1,2,RATE,0,'NONE','not compressed'))
            out.writeframes(np.rint(x*32767).astype('<i2').tobytes())
        print(name+suffix, 'duration',seconds,'peak %.3f rms %.3f' % (max(abs(x)),np.mean(x*x)**.5))
