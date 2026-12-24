"""Bake the original telescoping site rail Foley; uses no sampled material."""
import math
import random
import struct
import wave
from pathlib import Path

rate = 22050
rng = random.Random(304)
pcm = bytearray()
slow = mid = fast = 0.0
for i in range(round(0.625 * rate)):
    t = i / rate
    white = rng.uniform(-1, 1)
    slow += .035 * (white - slow)
    mid += .19 * (white - mid)
    fast += .46 * (white - fast)
    # Plastic-coated rail against its guide; changing drag rather than a pitched note.
    u = min(1., max(0., (t - .055) / .438))
    friction = math.sin(math.pi*u)**1.35
    s = friction * (.26 * (mid - slow) + .065 * (fast-mid)) * (1+.20*math.sin(33*u+22*u*u))
    # Base boot seats, slider catches, latch bottoms and settles.
    for start, amplitude, freq, damping in [(.008,.102,104,42),(.101,.044,152,55),
                                             (.485,.14,119,38),(.504,.071,208,64),
                                             (.529,.048,83,43)]:
        dt = t-start
        if dt >= 0:
            s += amplitude * min(dt/.0028,1) * math.exp(-dt*damping) * (
                .68*math.sin(math.tau*freq*dt) + .52*(mid-slow) + .21*(fast-mid))
    envelope = min(1, max(0, (.624-t)/.018))
    pcm.extend(struct.pack('<h', round(32767*s*envelope)))
out = Path(__file__).resolve().parents[1] / 'game/audio/field/construction_barrier.wav'
with wave.open(str(out), 'wb') as f:
    f.setparams((1,2,rate,0,'NONE','not compressed'))
    f.writeframes(pcm)
