"""Generate and validate the original score "A Light Below" (numpy + ffmpeg).

Run from any directory: python tools/compose_cave_music.py [--check]
No samples, plug-ins or third-party music required.
"""
import argparse
import pathlib
import subprocess
import tempfile
import wave

import numpy as np

RATE = 22050
DURATION = 64
SIZE = RATE * DURATION
OUT = pathlib.Path(__file__).resolve().parents[1] / "game/audio/a_light_below.ogg"

# Four slow tonal colors, revisited with a second ending. Unmetered swells
# between the beats and a sparse felt-key melody; no striking percussion.
CHORDS = [
    (38, 50, 57, 64, 65), (34, 53, 57, 60, 65),
    (41, 52, 55, 60, 67), (36, 48, 55, 62, 64),
    (38, 53, 60, 64, 69), (31, 50, 58, 62, 65),
    (34, 53, 57, 60, 64), (36, 52, 55, 62, 67),
]
KEYS = [(2,69), (5,64), (10.5,65), (16,60), (19,67), (22,64),
        (29,62), (34,69), (38,65), (44,62), (48,65), (52,60),
        (55,64), (59,62)]

def smooth(x):
    x = np.clip(x, 0, 1)
    return x*x*(3-2*x)

def compose():
    mix = np.zeros((SIZE,2))
    t = np.arange(SIZE)/RATE
    phase = np.pi*2*t/DURATION
    # Long, continuous open-fifth texture behind the keys, not a series
    # of six-second bursts. All periods fit the exact wrap interval.
    for i, pitch in enumerate([3680, 5520, 7360, 11743]):
        mode = np.sin(pitch * phase + 1.7 * i)
        swell = 0.62 + 0.22*np.cos((i+1)*phase+i)
        s = 0.00065 * mode * swell
        mix[:,0] += s
        mix[:,1] += 0.82 * np.roll(s, 144+i*136)

    def note(midi, start, duration, attack, release, strength, pan, kind):
        t = np.arange(round(duration * RATE)) / RATE
        f = 440 * 2 ** ((midi-69)/12)
        ph = 2*np.pi*f*t
        env = smooth(t/attack) * smooth((duration-t)/release)
        if kind == "pad":
            # Swollen reed / bowed glass, band-limited to a few partials.
            v = np.sin(ph) + .27*np.sin(ph*1.0019+.52) + .18*np.sin(ph*2+.2)
            v += .046*np.sin(ph*3-.79)
        else:
            env *= np.exp(-.59*t)
            v = np.sin(ph) + .21*np.exp(-1.3*t)*np.sin(ph*2+.2)
            v += .055*np.exp(-1.5*t)*np.sin(ph*3.007+.60)
        v *= strength*env
        ii = (round(start*RATE) + np.arange(t.size)) % SIZE
        mix[ii,0] += v*np.sqrt(1-pan)
        mix[ii,1] += v*np.sqrt(pan)

    for i,chord in enumerate(CHORDS):
        for j,midi in enumerate(chord):
            width = [.50,.29,.71,.42,.61][j]
            amplitudes = [.012,.0071,.0062,.0052,.0042]
            note(midi, i*8 - 1.45 + .22*j, 11.6 - .10*j, 3.9, 3.85,
                 amplitudes[j], width, "pad")
    for i,(start,midi) in enumerate(KEYS):
        note(midi, start, 4.65, .34, 2.1, (.0071 if i%4==0 else .0057),
             .36 if i%2 else .65, "key")
    pre = mix.copy()
    # Sparse dark room reflection; periodic rolls maintain identical wet
    # response at the seam (and remain soft even at full master volume).
    mix[:,0] += np.roll(pre[:,1],round(RATE*.229))*.11
    mix[:,1] += np.roll(pre[:,0],round(RATE*.317))*.09
    mix += np.roll(pre,round(RATE*.651),axis=0)*.055
    mix *= .0135 / np.sqrt(np.mean(mix**2))
    return np.round(mix*32767).astype("<i2")

def write():
    with tempfile.TemporaryDirectory() as d:
        path = str(pathlib.Path(d) / "music.wav")
        with wave.open(path,"wb") as file:
            file.setparams((2,2,RATE,0,"NONE","not compressed"))
            file.writeframes(compose().tobytes())
        subprocess.run(["ffmpeg","-v","error","-y","-i",path,"-map_metadata","-1",
                        "-c:a","libvorbis","-q:a","4",
                        "-metadata","title=A Light Below",str(OUT)], check=True)

def validate():
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",str(OUT),"-f","f32le","-"])
    pcm = np.frombuffer(raw, dtype="<f4").astype(float).reshape(-1,2)
    assert len(pcm) == SIZE, ("decoder trimmed loop",len(pcm),SIZE)
    rms = np.sqrt(np.mean(pcm**2))
    peak = np.max(np.abs(pcm))
    steps = np.diff(np.vstack((pcm[-1:],pcm)), axis=0)
    seam = np.max(np.abs(steps[0]))
    p99 = np.quantile(np.abs(steps[1:]), .99)
    bands = abs(np.fft.rfft(pcm,axis=0))**2
    hz = np.fft.rfftfreq(len(pcm),1/RATE)
    high = bands[hz>1600].sum()/bands.sum()
    local_rms = np.sqrt(np.mean(pcm[:(len(pcm)//(RATE//4))*(RATE//4)].reshape(-1,RATE//4,2)**2,axis=(1,2)))
    print(f"{len(pcm)/RATE:.2f} s stereo; RMS={rms:.5f}; peak={peak:.5f}; "
          f"seam step={seam:.6f} (normal p99={p99:.6f}); "
          f"energy >1.6 kHz={100*high:.5f}%; max 250ms RMS={max(local_rms):.5f}")
    assert .010 < rms < .017 and peak < .060
    assert seam < min(.0018,p99 * 1.15)
    assert high < .00004 and max(local_rms) < rms * 1.8

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="decode and validate without rebuilding")
    options = parser.parse_args()
    if not options.check:
        write()
    validate()
