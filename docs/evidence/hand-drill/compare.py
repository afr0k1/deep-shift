from pathlib import Path
import numpy as np,re,sys
from scipy.io import wavfile
from scipy.signal import correlate
records=[]
for folder in sys.argv[1:]:
 p=Path(folder)
 match=re.search(r'M01_DRILL_CAPTURE_OK ([\d.]+) (\d+) (\d+)',(p/'play').read_text())
 rate,s,e=int(float(match[1])),int(match[2]),int(match[3])
 r,y=wavfile.read(p/'motor.wav');r2,m=wavfile.read(p/'master.wav');assert r==r2==rate
 x=y[:,0].astype(float);i=s+r//2;n=min(2*r,e-i-5*r-r//8);assert n>r
 a=x[i:i+n];b=x[i+5*r-2000:i+5*r+2000+n];ref=correlate(b,a,mode='valid',method='fft')
 powers=np.r_[0,np.cumsum(b*b)];corr=ref/(np.linalg.norm(a)*np.sqrt(powers[n:]-powers[:-n])+1e-12);k=corr.argmax()
 print(p,r,'contact_seconds',(e-s)/r,'lag',5+(k-2000)/r,'max_corr',corr[k],'window',n/r,'dry RMS',np.sqrt(np.mean((x[s+r//2:e-r//2]/32768)**2)))
 records.append((m,s,e))
n=min(e-s for _,s,e in records)+int(.65*r)
pieces=[m[s-r//4:s-r//4+n] for m,s,e in records];wavfile.write('AB-master.wav',r,np.concatenate([pieces[0],np.zeros((round(.6*r),2),np.int16),pieces[1]]))
