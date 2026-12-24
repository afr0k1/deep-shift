"""Soft, felt-lined metal socket accepting a mineral: entirely authored one-shot."""
from math import exp, sin, tau
from pathlib import Path
import random, struct, wave

rate = 22050
duration = .34
rng = random.Random(308)
low = mid = 0.
pcm = bytearray()
for i in range(round(rate*duration)):
    t = i/rate
    v = rng.uniform(-1,1)
    low += .044*(v-low)
    mid += .21*(v-mid)
    # Brief leather/stone rub. No oscillator sustains after the seating contact.
    u = min(1.,t/.11)
    rub = (.16*(mid-low)+.10*low)*sin(.5*tau*u)**2
    d = max(0.,t-.072)
    # One low, quickly damped mechanical impulse with irregular edge texture.
    contact = min(1.,d/.005)*exp(-25*d)
    body = .15*sin(tau*(85*d+.64*(1-exp(-20*d)))) + .039*sin(tau*164*d)*exp(-16*d)
    s = rub + contact*(body+.12*low+.054*(mid-low))
    s *= min(1.,max(0.,(duration-t)/.043))
    pcm.extend(struct.pack('<h',round(32767*s)))
out = Path(__file__).resolve().parents[1]/'game/audio/field/store_crystal_seat.wav'
with wave.open(str(out),'wb') as f:
    f.setparams((1,2,rate,0,'NONE','not compressed')); f.writeframes(pcm)
