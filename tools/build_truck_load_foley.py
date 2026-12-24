"""One ore or crystal settling on the open transport bed; original synthetic Foley."""
from pathlib import Path
from math import sin, tau, exp
import random
import struct
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'game/audio/field'
for what in ('ore','crystal'):
    ore = what == 'ore'
    duration = .29 if ore else .225
    rng = random.Random(309 if ore else 310)
    lo = mid = hi = 0.
    pcm = bytearray()
    for i in range(round(RATE*duration)):
        t = i/RATE
        n = rng.uniform(-1,1)
        lo += .035*(n-lo)
        mid += .18*(n-mid)
        hi += .40*(n-hi)
        # One onset against the same shallow sheet. The ore's dull, rough
        # body damps the bed more slowly; the crystal makes a tighter contact.
        d = max(0.,t-(.023 if ore else .011))
        env = min(1.,d/(.007 if ore else .004))*exp(-(24. if ore else 39.)*d)
        bed = .110*sin(tau*(88*d+.35*(1-exp(-20*d))))+.037*sin(tau*157*d)*exp(-25*d)
        if ore:
            contact = .24*lo+.128*(mid-lo)+.025*sin(tau*57*d)
        else:
            contact = .10*lo+.24*(hi-mid)*exp(-32*d)+.053*sin(tau*269*d)*exp(-57*d)
        s = env*(bed+contact)*min(1.,max(0.,(duration-t)/.032))
        pcm.extend(struct.pack('<h',round(32767*s)))
    with wave.open(str(OUT/f'truck_load_{what}.wav'),'wb') as f:
        f.setparams((1,2,RATE,0,'NONE','not compressed'));f.writeframes(pcm)
