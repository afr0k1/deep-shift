#!/usr/bin/env python3
"""Deterministic data validation; synthetic metrics are not gameplay acceptance."""
import csv
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from summarize_acceptance_trace import HEADER, summarize


def frame(seq, stamp, tick, *, paused=False, mission="m01"):
    values = dict.fromkeys(HEADER, "0")
    values.update(record="frame", seq=str(seq), mono_us=str(stamp), delta_s="0.25",
                  mission=mission, tick=str(tick), speed="1", base_pace="0.8",
                  world="1", paused=str(int(paused)), display="synthetic",
                  render_method="synthetic", render_driver="synthetic",
                  width="1280", height="720", physics_hz="60",
                  max_physics_steps="8", time_scale="1", drawn_frames=str(seq),
                  scene_nodes="800", workers="3", buildings="1")
    return [values[key] for key in HEADER]


def footer(count):
    return ["end", str(count)] + [""] * (len(HEADER) - 2)


class TraceContract(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / "fixture.csv"
        self.rows = [
            frame(0, 1000000, 0), frame(1, 1250000, 6), frame(2, 1500000, 12),
            frame(3, 1750000, 12, paused=True), frame(4, 2000000, 12, paused=True),
            frame(5, 2250000, 12), frame(6, 2500000, 18), footer(7),
        ]

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, rows):
        with self.path.open("w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(HEADER)
            writer.writerows(rows)

    def cli(self):
        return subprocess.run([sys.executable, str(Path(__file__).with_name("summarize_acceptance_trace.py")),
                               str(self.path)], capture_output=True, text=True, check=False)

    def test_known_active_pause_active(self):
        self.write(self.rows)
        out = self.cli()
        self.assertEqual(out.returncode, 0, out.stderr)
        report = json.loads(out.stdout)
        self.assertEqual(report["frame_observations"], 7)
        self.assertEqual(report["excluded_transition_intervals"], 2)
        self.assertEqual(report["active_1x_wall_seconds"], .75)
        active, pause, resumed = report["segments"]
        self.assertEqual(active["observer_process_hz"], 4)
        self.assertEqual(active["observer_interval_ms"], {"p50": 250, "p95": 250, "p99": 250, "max": 250})
        self.assertEqual(active["actual_sim_tick_delta"], 12)
        self.assertEqual(active["expected_active_ticks_at_reported_settings"], 12)
        self.assertEqual(active["actual_over_expected_active_ticks"], 1)
        self.assertEqual(pause["phase"], "paused_or_modal")
        self.assertEqual(pause["actual_sim_tick_delta"], 0)
        self.assertIsNone(pause["expected_active_ticks_at_reported_settings"])
        self.assertEqual(resumed["actual_sim_tick_delta"], 6)

    def test_reset_and_unknown_clock_not_negative_throughput(self):
        self.write([frame(0, 1, 20), frame(1, 2, 0), frame(2, 3, -1),
                    frame(3, 4, -1), footer(4)])
        result = summarize(self.path)
        self.assertEqual(result["excluded_transition_intervals"], 2)
        self.assertIsNone(result["segments"][-1]["actual_sim_tick_delta"])
        self.assertIsNone(result["segments"][-1]["actual_over_expected_active_ticks"])

    def test_invalid_traces_fail_cli_without_json(self):
        for name in ("missing_stamp", "duplicate_stamp", "decreasing_stamp", "bad_seq",
                     "nonfinite_delta", "bad_flag", "short_row", "missing_footer",
                     "wrong_footer_count", "appended_frame", "missing_frames"):
            with self.subTest(name=name):
                rows = [r.copy() for r in self.rows]
                if name == "missing_stamp": rows[1][2] = ""
                if name == "duplicate_stamp": rows[1][2] = rows[0][2]
                if name == "decreasing_stamp": rows[1][2] = "1"
                if name == "bad_seq": rows[2][1] = "99"
                if name == "nonfinite_delta": rows[1][3] = "NaN"
                if name == "bad_flag": rows[1][8] = "2"
                if name == "short_row": rows[1].pop()
                if name == "missing_footer": rows.pop()
                if name == "wrong_footer_count": rows[-1][1] = "99"
                if name == "appended_frame": rows.append(frame(7, 2750000, 18))
                if name == "missing_frames": rows = [footer(0)]
                self.write(rows)
                out = self.cli()
                self.assertEqual(out.returncode, 2)
                self.assertFalse(out.stdout)
                self.assertIn("invalid acceptance trace", out.stderr)


if __name__ == "__main__":
    unittest.main()
