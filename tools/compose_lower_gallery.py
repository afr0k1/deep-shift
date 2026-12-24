"""Build the two-section exploratory score. No external audio/assets or AI models.
Requires NumPy + FFmpeg with libvorbis. Original A remains the shipping v319 PCM.
"""
from pathlib import Path
import subprocess as sp
import numpy as np
from compose_cave_music import RATE as SR
BASE=Path(__file__).resolve().parents[1]/'game/audio'
SIZE=64*SR
def soft(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def section():
    # A quiet answer to the D-minor opener: unmetered cello-like low dyads,
    # and widely spaced breathy viola responses rather than keys or percussion.
    m=np.zeros((SIZE,2))
    def voice(p,start,length,amp,pan,color):
        t=np.arange(round(SR*length))/SR
        hz=440*2**((p-69)/12)
        phase=2*np.pi*hz*t+.085*np.sin(2*np.pi*(3.25+.09*pan)*t)
        env=soft(t/(2.05 if color else 3.2))*soft((length-t)/(3.4 if color else 4.1))
        v=np.sin(phase)+(.14 if color else .29)*np.sin(2*phase+.3)
        v+=(.034 if color else .082)*np.sin(3*phase-.28)
        a=amp*env*(.90+.10*np.cos(t*.8+.3))*v
        i=(int(start*SR)+np.arange(len(t)))%SIZE
        m[i,0]+=a*np.sqrt(1-pan);m[i,1]+=a*np.sqrt(pan)
    for i,(lo,hi) in enumerate([(38,53),(41,55),(36,52),(43,58),(34,53),(36,55),(33,52),(38,57)]):
        voice(lo,i*8-2,13,.014,.43,0);voice(hi,i*8-.7,11,.007,.62,0)
    for i,(s,p,d) in enumerate([(4,62,7),(14,60,6),(23,57,8),(36,65,8),(45,64,7),(56,60,8)]):
        voice(p,s,d,.0061,.30 if i%2 else .70,1)
    dry=m.copy()
    m[:,0]+=np.roll(dry[:,1],int(SR*.38))*.11
    m[:,1]+=np.roll(dry[:,0],int(SR*.47))*.11
    return m*(.0122/np.sqrt(np.mean(m*m)))
def build():
    a=np.frombuffer(sp.check_output(['ffmpeg','-v','error','-i',str(BASE/'a_light_below.ogg'),'-f','f32le','-']),'<f4').reshape(-1,2)
    assert len(a)==SIZE
    b=section()
    # Both sections wrap naturally. Start their overlap with the actual
    # final four seconds of the entering section, then continue at its first sample.
    x=soft(np.arange(4*SR)/(4*SR))[:,None]
    count=len(x);mix=np.concatenate([a,b])
    for n,first,second in [(SIZE,a,b),(2*SIZE,b,a)]:
        mix[n-count:n]=first[-count:]*np.cos(x*np.pi/2)+second[-count:]*np.sin(x*np.pi/2)
    sp.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','pipe:','-c:a','libvorbis','-q:a','5','-metadata','title=A Light Below / The Lower Gallery',str(BASE/'cavern_suite.ogg')],input=mix.astype('<f4').tobytes(),check=True)
if __name__=='__main__':build()
