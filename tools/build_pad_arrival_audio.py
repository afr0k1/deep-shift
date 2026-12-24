"""One-shot materialisation Foley. Deterministic synthesis; no source recordings."""
import math
import random
import struct
import wave
from pathlib import Path

rate = 22050
duration = .84
rng = random.Random(306)
phase = lo = mid = 0.
pcm = bytearray()
for i in range(round(rate*duration)):
    t = i/rate
    # Field pressure swells broadly and contracts, with a damped landing.
    u = min(1.,t/.57)
    field = math.sin(math.pi*u)**1.4
    noise = rng.uniform(-1, 1)
    lo += .027*(noise-lo)
    mid += .21*(noise-mid)
    phase += math.tau*(64.+51.*math.sin(math.pi*u)**2)/rate
    s = field*(.073*math.sin(phase)+.013*math.sin(phase*1.63+.8)+.22*(mid-lo))
    d = max(0.,t-.49)
    s += min(1.,d/.008)*math.exp(-18*d)*(.12*math.sin(math.tau*(61*d+1.25*(1-math.exp(-11*d))))+.19*lo)
    s *= min(1.,max(0.,(duration-t)/.070))
    pcm.extend(struct.pack('<h',round(32767*s)))
out = Path(__file__).resolve().parents[1]/'game/audio/field/teleport_pad_materialize.wav'
with wave.open(str(out),'wb') as f:
    f.setparams((1,2,rate,0,'NONE','not compressed')); f.writeframes(pcm)
