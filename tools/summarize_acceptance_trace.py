#!/usr/bin/env python3
"""Validate and summarize passive Godot frame observations; never grade acceptance."""
import argparse
import csv
import json
import math
import re
import sys

HEADER = ("record seq mono_us delta_s mission tick speed base_pace world menu pause_menu "
          "modal paused finished failed display render_method render_driver width height "
          "engine_max_fps physics_hz max_physics_steps time_scale drawn_frames scene_nodes "
          "workers buildings piles revealed creatures render_objects render_primitives draw_calls").split()
FLAGS = ["world", "menu", "pause_menu", "modal", "paused", "finished", "failed"]
COUNTS = ["width", "height", "engine_max_fps", "physics_hz", "max_physics_steps",
          "drawn_frames", "scene_nodes", "workers", "buildings", "piles", "revealed", "creatures"]
RENDER_COUNTS = ["render_objects", "render_primitives", "draw_calls"]
FLOATS = ["delta_s", "speed", "base_pace", "time_scale"]
CONFIG = ["speed", "base_pace", "display", "render_method", "render_driver", "width",
          "height", "engine_max_fps", "physics_hz", "max_physics_steps", "time_scale"]


def integer(value, name, minimum=0):
    if not re.fullmatch(r"-?[0-9]+", value):
        raise ValueError(f"{name}: expected integer")
    n = int(value)
    if n < minimum:
        raise ValueError(f"{name}: below {minimum}")
    return n


def number(value, name):
    try:
        n = float(value)
    except ValueError as exc:
        raise ValueError(f"{name}: expected number") from exc
    if not math.isfinite(n) or n < 0:
        raise ValueError(f"{name}: not a finite nonnegative number")
    return n


def validate_frame(raw):
    row = dict(zip(HEADER, raw))
    row["seq"] = integer(row["seq"], "seq")
    row["mono_us"] = integer(row["mono_us"], "mono_us")
    # Old saves can have unknown elapsed time (-1); do not invent a zero.
    row["tick"] = integer(row["tick"], "tick", -1)
    for name in COUNTS:
        row[name] = integer(row[name], name)
    for name in RENDER_COUNTS:
        row[name] = integer(row[name], name, -1)
    for name in FLOATS:
        row[name] = number(row[name], name)
    if row["base_pace"] <= 0 or row["speed"] <= 0 or row["physics_hz"] <= 0 or row["max_physics_steps"] <= 0:
        raise ValueError("invalid speed/base/physics configuration")
    for name in FLAGS:
        if row[name] not in ("0", "1"):
            raise ValueError(f"{name}: expected 0 or 1")
        row[name] = int(row[name])
    if not re.fullmatch(r"[a-zA-Z0-9_-]{0,80}", row["mission"]):
        raise ValueError("invalid mission ID")
    if any(not row[name].strip() for name in ("display", "render_method", "render_driver")):
        raise ValueError("missing reported display/rendering metadata")
    return row


def phase(row):
    if row["menu"] or not row["world"]:
        return "menu"
    if row["failed"]:
        return "failed"
    if row["finished"]:
        return "finished"
    if row["modal"] or row["pause_menu"] or row["paused"]:
        return "paused_or_modal"
    return "active" if row["mission"] else "unknown"


def same_segment(previous, current):
    if previous["mission"] != current["mission"] or any(previous[k] != current[k] for k in FLAGS + CONFIG):
        return False
    # Mission resets, cold Continue and old unknown clocks are boundaries,
    # not negative performance. Drop the interval across such transitions.
    return current["tick"] >= previous["tick"] and (current["tick"] == -1) == (previous["tick"] == -1)


def rounded(n):
    return round(n, 6)


class Segment:
    def __init__(self, first):
        self.first = self.last = first
        self.intervals_us = []
        self.engine_delta_s = 0.0
        self.max_counts = {name: first[name] for name in COUNTS + RENDER_COUNTS}

    def add(self, row):
        self.intervals_us.append(row["mono_us"] - self.last["mono_us"])
        self.engine_delta_s += row["delta_s"]
        self.last = row
        for name in self.max_counts:
            self.max_counts[name] = max(self.max_counts[name], row[name])

    def report(self):
        periods = sorted(self.intervals_us)
        count = len(periods)
        wall = sum(periods) / 1e6
        start = self.first
        final = self.last
        ticks = final["tick"] - start["tick"] if start["tick"] >= 0 else None
        drawn = final["drawn_frames"] - start["drawn_frames"]
        active = phase(start) == "active"
        expected = wall * 30 * start["base_pace"] * start["speed"] * start["time_scale"] if active else None
        stats = {
            "mission": start["mission"] or None,
            "phase": phase(start),
            "flags": {name: start[name] for name in FLAGS},
            "observations": count + 1,
            "measured_intervals": count,
            "first_seq": start["seq"],
            "last_seq": final["seq"],
            "wall_seconds": rounded(wall),
            "observer_process_hz": rounded(count / wall) if wall else None,
            "engine_delta_sum_seconds": rounded(self.engine_delta_s),
            "reported_drawn_frame_delta": drawn,
            "reported_drawn_frame_hz": rounded(drawn / wall) if wall else None,
            "actual_sim_tick_delta": ticks,
            "expected_active_ticks_at_reported_settings": rounded(expected) if expected is not None else None,
            "actual_over_expected_active_ticks": rounded(ticks / expected) if ticks is not None and expected else None,
            "configuration": {name: start[name] for name in CONFIG},
            "maximum_observed_scene_counts": {name: self.max_counts[name] for name in COUNTS[6:] + RENDER_COUNTS},
        }
        # Nearest-rank percentiles, explicitly based on OS observation
        # intervals, not measured presentation/swap intervals.
        stats["observer_interval_ms"] = {
            f"p{p}": rounded(periods[math.ceil(p / 100 * count) - 1] / 1000) if count else None
            for p in (50, 95, 99)
        }
        stats["observer_interval_ms"]["max"] = rounded(periods[-1] / 1000) if count else None
        return stats


def summarize(path):
    segments = []
    segment = None
    previous = None
    total = 0
    boundary_intervals = 0
    ended = False
    displays = set()
    with open(path, newline="", encoding="utf-8") as handle:
        reader = csv.reader(handle, strict=True)
        if next(reader, None) != HEADER:
            raise ValueError("missing or unexpected trace header")
        for fields in reader:
            line = reader.line_num
            if ended:
                raise ValueError(f"line {line}: data after terminal footer")
            if len(fields) != len(HEADER):
                raise ValueError(f"line {line}: wrong field count")
            if fields[0] == "end":
                if integer(fields[1], "footer seq") != total or any(fields[2:]):
                    raise ValueError(f"line {line}: invalid terminal footer")
                ended = True
                continue
            if fields[0] != "frame":
                raise ValueError(f"line {line}: invalid record")
            try:
                row = validate_frame(fields)
                if row["seq"] != total:
                    raise ValueError("missing/duplicate frame sequence")
                if previous and row["mono_us"] <= previous["mono_us"]:
                    raise ValueError("OS monotonic timestamps must strictly increase")
                if previous and row["drawn_frames"] < previous["drawn_frames"]:
                    raise ValueError("drawn frame counter went backwards")
            except ValueError as exc:
                raise ValueError(f"line {line}: {exc}") from exc
            displays.add(row["display"])
            if previous is None or not same_segment(previous, row):
                if segment is not None:
                    segments.append(segment.report())
                    boundary_intervals += 1
                segment = Segment(row)
            else:
                segment.add(row)
            previous = row
            total += 1
    if not ended or total < 2:
        raise ValueError("incomplete trace: require terminal footer and at least two frame samples")
    segments.append(segment.report())
    active = [s for s in segments if s["phase"] == "active" and s["measured_intervals"]]
    return {
        "trace_complete": True,
        "frame_observations": total,
        "excluded_transition_intervals": boundary_intervals,
        "display_servers_reported": sorted(displays),
        "active_wall_seconds": rounded(sum(s["wall_seconds"] for s in active)),
        "active_1x_wall_seconds": rounded(sum(s["wall_seconds"] for s in active
                                              if s["configuration"]["speed"] == 1)),
        "segments": segments,
        "interpretation": [
            "Diagnostic observer process timing, not presentation/swap/recording FPS.",
            "Reported rendering method/driver may be configured even on a no-draw backend; headless has no raster acceptance.",
            "Tick ratios are contextual, not pass/fail thresholds. Unknown old elapsed clocks are null.",
            "Scene trace cannot prove image quality, audio, human playability or original PC timing.",
        ],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", help="complete frame trace CSV")
    args = parser.parse_args()
    try:
        result = summarize(args.trace)
    except (OSError, UnicodeError, csv.Error, ValueError, OverflowError) as exc:
        print(f"invalid acceptance trace: {exc}", file=sys.stderr)
        return 2
    print(json.dumps(result, ensure_ascii=False, indent=2, allow_nan=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
