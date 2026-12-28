"""Measure existing real-time game output. No audio generation or normalization."""
import json
import sys
from pathlib import Path
import numpy as np
from check_live_fleet_pcm import db, read, rms


def main(root):
    results = {}
    near = None
    for mode in ("full", "no_order", "far", "machines_off", "mute", "default"):
        folder = root / mode
        m = json.loads((folder / "mix.json").read_text())
        ws = {p.stem: read(p) for p in folder.glob("*.wav")}
        assert set(ws) == {"master", "other", "pulse", "drill", "foot"}
        assert all(len(s) == m["frames"] and np.max(np.abs(s)) < .999 for s in ws.values())
        assert 4 <= m["frames"]/44100 < 4.2 and m["start_tick"] == 648
        pulse, other, master = (ws[k] for k in ("pulse", "other", "master"))
        events = [e for e in m["events"] if e[0] == "pulse"]
        if mode == "no_order":
            assert not events and not np.any(pulse) and m["disruptions"] > 0
        else:
            assert len(events) == 1 and events[0][1] == 680 and events[0][3:] == [2, 5]
            assert m["disruptions"] == 0
        out = {"frames": len(master), "master_peak_dBFS": db(np.max(abs(master))),
               "pulse_tick": events[0][1] if events else None, "network_disrupted": bool(m["disruptions"])}
        if mode in ("mute", "default"):
            assert not any(np.any(a) for a in ws.values())
        else:
            combined = (pulse + other) * m["field_bus_gain"]
            a = max(0, min(len(combined)-18000, int(np.argmax(abs(combined[:, 0]))) - 4096))
            score = np.correlate(master[a:a+8448, 0], combined[a:a+8192, 0], "valid")
            delay = int(np.argmax(score)); error = rms(master[delay:] - combined[:len(master)-delay])
            assert error < .00004, (mode, delay, error)
            out.update(master_delay=delay, master_reconstruction_error_dBFS=db(error))
        active = np.where(np.max(np.abs(pulse), axis=1) > 1/32768)[0]
        if mode in ("full", "machines_off"):
            assert len(active) and len(np.split(active, np.where(np.diff(active)>4410)[0]+1)) == 1
            lo, hi = active[0], active[-1]+1
            assert -4096 < lo-events[0][2] < 8192
            audible_pulse = pulse[lo:hi]
            out.update(pulse_seconds=round((hi-lo)/44100,4), pulse_RMS_dBFS=db(rms(audible_pulse)),
                       other_RMS_dBFS=db(rms(other[lo:hi])), pulse_to_other_dB=db(rms(audible_pulse)/rms(other[lo:hi])))
            if mode == "full":
                rows = [r for r in m["trace"] if lo <= r[1] < hi]
                assert rows and min(len(r[2]) for r in rows) >= 2 and max(r[3] for r in rows) >= 1
                assert rms(ws["foot"][lo:hi]) > .0001 and rms(ws["drill"][lo:hi]) > .0001
                near = audible_pulse
                out.update(drillers_at_pulse=[len(r[2]) for r in m["trace"] if r[0]==680][0],
                           min_drillers_during_pulse=min(len(r[2]) for r in rows),
                           foot_RMS_dBFS=db(rms(ws["foot"][lo:hi])), drill_RMS_dBFS=db(rms(ws["drill"][lo:hi])))
            else:
                assert near is not None and np.array_equal(audible_pulse, near)
                out["normal_and_muted_machine_pulse_identical"] = True
        else:
            assert not len(active)
        results[mode] = out
    print(json.dumps(results, ensure_ascii=False, indent=2))
if __name__ == "__main__":
    main(Path(sys.argv[1]))
