"""Measure existing real output only, not a simulator, sound generator or listening test."""
import json
import sys
import wave
from pathlib import Path
import numpy as np


def rms(x):
    return float(np.sqrt(np.mean(np.square(x))))


def db(x):
    return round(20 * np.log10(x), 2) if x > 0 else None


def read(f):
    with wave.open(str(f), "rb") as wav:
        assert (wav.getframerate(), wav.getnchannels(), wav.getsampwidth()) == (44100, 2, 2)
        return np.frombuffer(wav.readframes(wav.getnframes()), "<i2").reshape(-1, 2) / 32768.


def measures(folder, revised):
    out = {}
    for mode in ("full", "machines_off", "far", "mute", "default") + (("controls",) if revised else ()):
        d = folder / mode
        m = json.loads((d / "mix.json").read_text())
        ws = {p.stem: read(p) for p in d.glob("*.wav")}
        master, other, warning = ws["master"], ws["other"], ws["warning"]
        assert set(ws) == {"master", "other", "warning", "impact", "drill", "foot"}
        assert all(len(s) == m["frames"] and np.max(np.abs(s)) < .999 for s in ws.values())
        assert 14 <= len(master) / 44100 < 14.2 and m["start_tick"] == 3
        assert [x[1:4] for x in m["warnings"]] == [[8, 12, t] for t in (67, 172, 277)]
        assert [x[1:4] for x in m["impacts"]] == [[7, 13, t] for t in (96, 201, 306)]
        assert any(row[3] for row in m["trace"])
        data = {"frames": len(master), "master_peak_dBFS": db(np.max(abs(master)))}
        if mode in ("mute", "default"):
            assert not any(np.any(a) for a in ws.values())
        else:
            # Master has a final safety limiter with look-ahead. Find its actual
            # sample delay; compare the two recorded sends against the output.
            summed = m["field_bus_gain"] * (warning + other)
            k = int(np.argmax(abs(summed[:, 0])))
            a = max(0, min(len(summed) - 20000, k - 4096))
            score = np.correlate(master[a:a + 8192 + 256, 0], summed[a:a + 8192, 0], "valid")
            delay = int(np.argmax(score))
            error = rms(master[delay:] - summed[:len(master) - delay])
            assert error < .00004, (folder, mode, delay, error)
            data.update(master_delay=delay, sum_error_dBFS=db(error))
        active = np.where(np.max(np.abs(warning), axis=1) > .0005)[0]
        if mode in ("full", "machines_off", "controls"):
            # Join sub-100 ms silent gaps within the same actual pulse.
            spans = np.split(active, np.where(np.diff(active) > 4410)[0] + 1)
            assert len(spans) in ((2, 3) if mode == "controls" else (3,))
            data["pulses"] = []
            seen = []
            for span in spans:
                lo, hi = span[0], span[-1] + 1
                n = min(range(3), key=lambda k: abs(lo - m["warnings"][k][-1]))
                seen.append(n)
                assert hi > lo and 0 <= (lo - m["warnings"][n][-1]) / 44100 < .25
                assert m["impacts"][n][-1] > hi
                wr = rms(warning[lo:hi]); bg = rms(other[lo:hi])
                data["pulses"].append({"seconds": round((hi-lo)/44100, 3), "warning_dBFS": db(wr),
                                       "other_dBFS": db(bg), "contrast_dB": db(wr/bg)})
            if mode == "controls":
                assert 0 in seen and 2 in seen
            else:
                assert all(.56 < p["seconds"] < .65 for p in data["pulses"])
        else:
            assert not active.size
        if revised and mode in ("full", "controls"):
            assert min(r[4] for r in m["trace"]) == -6. and m["trace"][-1][4] == 0.
        out[mode] = data
    return out


if __name__ == "__main__":
    before = measures(Path(sys.argv[1]), False)
    after = measures(Path(sys.argv[2]), True)
    diffs = []
    for a, b in zip(before["full"]["pulses"], after["full"]["pulses"]):
        assert abs(b["warning_dBFS"] - a["warning_dBFS"]) < .1
        diffs.append(round(b["contrast_dB"] - a["contrast_dB"], 2))
    assert min(diffs[1:]) > 3.5, diffs
    print(json.dumps({"before": before, "after": after, "close_contrast_change_dB": diffs}, indent=2))
