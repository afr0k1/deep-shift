"""Measure the real captures and assert comparative properties; generates no audio."""
import json
import sys
import wave
from pathlib import Path
import numpy as np


def read(path):
    with wave.open(str(path), 'rb') as w:
        assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (2, 2, 44100)
        return np.frombuffer(w.readframes(w.getnframes()), dtype='<i2').reshape(-1, 2) / 32768.


def db(linear):
    return round(float(20*np.log10(linear)), 2) if linear > 0 else None


def rms(x):
    return np.sqrt(np.mean(np.square(x)))


def windows(x):
    n = 2205  # 50 ms, both channels
    return np.sqrt(np.mean(np.square(x[:len(x)//n*n]).reshape(-1, n, 2), axis=(1, 2)))


def main(root):
    results = {}
    machine_signals = {}
    start_tick = None
    for mode in ('full', 'quarter', 'machines_off', 'mute', 'far', 'default'):
        meta = json.loads((root/mode/'mix.json').read_text())
        ws = {p.stem: read(p) for p in (root/mode).glob('*.wav')}
        assert all(len(s) == meta['frames']['master'] for s in ws.values())
        if start_tick is None:
            start_tick = meta['start_tick']
        assert meta['start_tick'] == start_tick and 17 <= len(ws['master'])/44100 < 17.2
        assert sorted((e[0], e[1]) for e in meta['receipts']) == [(1, ['crystal']), (2, ['crystal'])]
        assert all(np.max(abs(s)) < 0.999 for s in ws.values()), mode
        for chan in ['master', 'machine_post', 'foot', 'freight']:
            assert chan in ws
        if mode in ('mute', 'default'):
            assert all(not np.any(s) for s in ws.values())
        if mode == 'machines_off':
            assert not np.any(ws['machine_post']) and np.any(ws['master']) and np.any(ws['freight'])
        result = {
            'seconds': round(len(ws['master'])/44100, 4),
            'peak_dBFS': db(np.max(abs(ws['master']))),
            'master_RMS_dBFS': db(rms(ws['master'])),
            'machine_RMS_dBFS': db(rms(ws['machine_post'])),
            'foot_peak_dBFS': db(np.max(abs(ws['foot']))),
            'freight_peak_dBFS': db(np.max(abs(ws['freight']))),
            'receipts_ticks': [e[2] for e in meta['receipts']],
        }
        if mode == 'full':
            block = {name: windows(s) > 10**(-70/20) for name, s in ws.items()}
            n = len(block['master'])
            trace = meta['trace']
            samples = [row[1] for row in trace]
            nearest = np.maximum(0, np.searchsorted(samples, np.arange(n)*2205+1102, side='right')-1)
            twotrucks = np.zeros(n, bool)
            for i, t in enumerate(nearest):
                owners = trace[t][2]
                twotrucks[i] = all(owner in owners and block['engine'+str(owners.index(owner))][i] for owner in (1, 2))
            result.update({
                'two_loaded_or_collecting_truck_engines_s': round(np.sum(twotrucks)*.05, 2),
                'two_trucks_plus_drill_s': round(np.sum(twotrucks & block['drill'])*.05, 2),
                'two_trucks_plus_footfalls_s': round(np.sum(twotrucks & block['foot'])*.05, 2),
                'foot_drill_receivers': sorted(set(x for row in trace for x in row[3] if x >= 3)),
                'engine_LR_RMS_dBFS_first_0_6s': [
                    [db(rms(ws['engine'+str(i)][:26460, side])) for side in (0,1)] for i in range(3)
                ],
            })
            assert result['two_trucks_plus_drill_s'] >= .25 and len(result['foot_drill_receivers']) == 2, result
            assert np.any(block['foot']) and len(meta['actors']) == 3, result
        if mode in ("full", "quarter", "far"):
            machine_signals[mode] = ws["machine_post"]
        results[mode] = result
    rate = 44100
    a, b = machine_signals['full'], machine_signals['quarter']
    measured = db(rms(b)/rms(a))
    assert -14.5 < measured < -9.5, measured
    # Compare the same interval on the original camera and from the actual
    # depot. Master also includes nearby base sounds: never treat it as a
    # solo engine. The machine stem deliberately contains no such ambience.
    near = rms(a[:3*rate])
    depot = rms(machine_signals['far'][:3*rate])
    results['comparison'] = {
        'machine_25_vs_100_dB': measured,
        'depot_vs_east_first_3s_machine_dB': db(depot/near),
        'same_receipts_across_settings': len(set(tuple(r['receipts_ticks']) for r in results.values())) == 1
    }
    assert depot < .5*near
    assert results['comparison']['same_receipts_across_settings']
    print(json.dumps(results, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main(Path(sys.argv[1]))
