"""Measure native Godot PCM. This analysis creates neither music nor sounds."""
import json
import sys
from pathlib import Path
import numpy as np
from check_live_fleet_pcm import db, read, rms


def metrics(x):
    return {"rms_dBFS": db(rms(x)), "peak_dBFS": db(np.max(abs(x))), "nonzero_samples": int(np.count_nonzero(x)),
            "clipped_samples": int(np.count_nonzero(abs(x) >= 32767/32768))}


def bursts(x):
    active = np.where(np.max(abs(x), axis=1) > 1/32768)[0]
    if not len(active):
        return []
    return [(g[0], g[-1]+1) for g in np.split(active, np.where(np.diff(active) > 4410)[0]+1)]


def main(root):
    results = {}
    baseline_events = None
    for mode in ("full", "no_alert", "mute", "default", "machines_off"):
        folder = root/mode
        m = json.loads((folder/"mix.json").read_text())
        ws = {p.stem: read(p) for p in folder.glob("*.wav")}
        expected={"master", "other", "freeze", "rock", "machine", "engine", "foot", "freight"}
        if mode=="machines_off":expected.add("machine_post")
        assert set(ws) == expected, (mode, list(ws))
        assert all(len(s) == m["frames"] for s in ws.values())
        rate = m["rate"]; master = ws["master"]
        assert rate == 44100 and m["start_tick"] == 3868 and 22 <= len(master)/rate < 22.2
        events = m["events"]
        exact_outcomes = {name:[r[1:2]+r[3:] for r in events if r[0]==name and r[1]<=4352] for name in ("freeze","receipt","loss","truck_load_crystal")}
        if mode == "full":
            baseline_events = exact_outcomes
        if mode == "no_alert":
            assert not exact_outcomes["freeze"] and len(exact_outcomes["receipt"])==4
        else:
            assert baseline_events==exact_outcomes, (mode, baseline_events, exact_outcomes)
            assert len(exact_outcomes["receipt"])==5
        a = {name: metrics(w) for name,w in ws.items()}
        assert a["master"]["clipped_samples"]==0
        assert a["master"]["peak_dBFS"] is None if mode in ("mute","default") else a["master"]["peak_dBFS"]<0.
        row={"seconds":round(len(master)/rate,4),"start_tick":m["start_tick"],"end_tick":m["end_tick"],"events_through_tick_4352":exact_outcomes,"all_captured_event_times":events,"stems":a,"audible_engine_actors":m["actors"]}
        # Crest factor and the 5th/95th percentiles of active 50 ms RMS
        # windows are explicit, not a standardized loudness/DR score.
        n=2205
        levels=np.sqrt(np.mean(master[:len(master)//n*n].reshape(-1,n,2)**2,axis=(1,2)))
        active=levels[levels>1/32768]
        if len(active):
            row["dynamic_range"]={"crest_factor_dB":round(a["master"]["peak_dBFS"]-a["master"]["rms_dBFS"],2),
                                  "active_50ms_P5_RMS_dBFS":db(np.percentile(active,5)),
                                  "active_50ms_P95_RMS_dBFS":db(np.percentile(active,95)),
                                  "active_50ms_P95_minus_P5_dB":db(np.percentile(active,95)/np.percentile(active,5))}
        if mode in ("mute","default"):
            assert all(not np.any(w) for w in ws.values())
        else:
            combined=(ws["freeze"]+ws["rock"]+ws["other"])*m["field_bus_gain"]
            peak=int(np.argmax(np.abs(combined[:,0])))
            i=max(0,min(len(master)-10000,peak-4096))
            score=np.correlate(master[i:i+8448,0],combined[i:i+8192,0],"valid")
            delay=int(np.argmax(score)); residual=rms(master[delay:]-combined[:len(master)-delay])
            row.update(master_delay=delay, master_reconstruction_error_dBFS=db(residual))
            assert residual < .00004, (mode,delay,residual)
            if mode=="machines_off": assert not np.any(ws["machine_post"]) and np.any(ws["machine"])
            else:
                assert a["machine"]["nonzero_samples"]>0 and a["engine"]["nonzero_samples"]>0
                assert len(m["actors"])>=3
            if mode=="no_alert":
                assert not np.any(ws["freeze"])
            else:
                rows=[]; windows=bursts(ws["freeze"]); assert windows
                cues=[r for r in events if r[0]=="freeze"]
                for lo,hi in windows:
                    nearest=min(cues,key=lambda e:abs(e[2]-lo))
                    assert -4096 < lo-nearest[2] < 8192, (mode,nearest,lo,hi)
                    fr=ws["freeze"][lo:hi];other=ws["other"][lo:hi]+ws["rock"][lo:hi]
                    tr=[t for t in m["trace"] if lo<=t[1]<hi]
                    rows.append({"freeze_tick":nearest[1],"guard":nearest[3],"den":nearest[4],"audible_seconds":round((hi-lo)/rate,4),
                                "freeze_RMS_dBFS":db(rms(fr)),"rest_RMS_dBFS":db(rms(other)),
                                "freeze_to_rest_dB":db(rms(fr)/rms(other)) if rms(other)>0 else None,
                                "engine_RMS_dBFS":db(rms(ws["engine"][lo:hi])),"foot_RMS_dBFS":db(rms(ws["foot"][lo:hi])),
                                "rock_RMS_dBFS":db(rms(ws["rock"][lo:hi])),"freight_RMS_dBFS":db(rms(ws["freight"][lo:hi])),
                                "max_moving_trucks":max((len(t[3]) for t in tr),default=0),
                                "max_audible_engine_slots":max((len(t[2]) for t in tr),default=0)})
                row["recorded_freeze_bursts"]=rows
                assert len(rows)<=len(cues)
                row["freeze_events_without_separate_recorded_burst"]=[e[1] for e in cues if not any(r["freeze_tick"]==e[1] for r in rows)]
            if mode in ("full","no_alert"):
                assert a["freight"]["nonzero_samples"]>0 and a["foot"]["nonzero_samples"]>0 and a["rock"]["nonzero_samples"]>0
        results[mode]=row
    print(json.dumps(results,ensure_ascii=False,indent=2))


if __name__=="__main__":
    main(Path(sys.argv[1]))
