#!/usr/bin/env python3
"""Opt-in local Android debug-save backup/restore. No root; no old-app writes.

Run only after manually saving and closing both games. ADB must already be
authorized on the user's own phone. Default mode reads #185 and creates a
local, non-overwriting ZIP. Restore requires a separate --restore-preview
request, refuses any pre-existing preview save data, and verifies copied bytes.
No network or account operations. Not tested on an actual Android device.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import shlex
import subprocess
import sys
import zipfile

OLD = "io.github.afr0k1.deepshift"
PREVIEW = "io.github.afr0k1.deepshift.preview"
MAX_FILE = 64 * 1024 * 1024
MAX_TOTAL = 256 * 1024 * 1024
INDEX = "_deep_shift_backup.json"
PATTERN = re.compile(
    r"(?:(?:campaign_positions/[2-5]/)?(?:campaign\.cfg|mission_save\.rrs|"
    r"(?:advanced|laser|belt|crusher|carrier|slug|drill_relay|power_reserve|power_bay)_practice\.rrs|"
    r"mission_checkpoints/[mt][0-9]{2}\.rrs)|graphics\.cfg|campaign_position\.cfg)(?:\.bak)?"
)

def allowed(path: str) -> bool:
    return PATTERN.fullmatch(path) is not None

def adb_run(adb: str, *args: str, data: bytes | None = None,
            ok: tuple[int, ...] = (0,)) -> subprocess.CompletedProcess:
    result = subprocess.run([adb, *args], input=data, capture_output=True, timeout=100)
    if result.returncode not in ok:
        raise RuntimeError(f"ADB failed ({result.returncode}): {result.stderr.decode(errors='replace').strip()}")
    return result

def remote(adb: str, pkg: str, command: str, *, data: bytes | None = None) -> bytes:
    # A single quoted remote command: no host shell, no interpolation of
    # paths outside the strict allow-list.
    verb = "shell" if data is not None else "exec-out"
    prefix = ("shell", "-T") if verb == "shell" else ("exec-out",)
    remote_cmd = f"run-as {pkg} sh -c {shlex.quote(command)}"
    return adb_run(adb, *prefix, remote_cmd, data=data).stdout

def require_closed(adb: str, pkg: str) -> None:
    result = adb_run(adb, "shell", "pidof", pkg, ok=(0, 1))
    if result.stdout.strip():
        raise RuntimeError(f"Save and close {pkg} (App info → Force stop) before trying again.")
    if result.stderr.strip():
        raise RuntimeError("Cannot verify that the app is closed; stopped without copying.")

def list_saves(adb: str, pkg: str) -> list[str]:
    # Only inspect the app-private files directory using Android's debug
    # run-as mechanism. Never read arbitrary storage or unrelated app files.
    raw = remote(adb, pkg, "if [ -d files ]; then find files -type f; fi")
    return sorted({line[6:] for line in raw.decode("utf-8").splitlines()
                   if line.startswith("files/") and allowed(line[6:])})

def read_save(adb: str, pkg: str, name: str) -> bytes:
    if not allowed(name):
        raise ValueError(f"Unexpected path {name!r}")
    data = remote(adb, pkg, "cat " + shlex.quote("files/" + name))
    if not data or len(data) > MAX_FILE:
        raise RuntimeError(f"Invalid save size for {name}")
    return data

def backup(adb: str, destination: Path) -> int:
    require_closed(adb, OLD)
    paths = list_saves(adb, OLD)
    if not paths:
        raise RuntimeError("No compatible save files found; old app was not changed.")
    entries = {}
    total = 0
    # Read before creating the archive; fail without touching the old app.
    for name in paths:
        data = read_save(adb, OLD, name)
        total += len(data)
        if total > MAX_TOTAL:
            raise RuntimeError("Backup exceeds conservative size bound.")
        entries[name] = data
    with destination.open("xb") as fp, zipfile.ZipFile(fp, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in entries.items():
            z.writestr(name, data)
        z.writestr(INDEX, json.dumps({"source": OLD, "files": {
            name: hashlib.sha256(data).hexdigest() for name, data in entries.items()
        }}, ensure_ascii=False))
    return len(entries)

def load_backup(path: Path) -> dict[str, bytes]:
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        if len(set(names)) != len(names) or INDEX not in names:
            raise RuntimeError("Invalid backup archive.")
        if z.getinfo(INDEX).file_size > 256000:
            raise RuntimeError("Invalid backup index size.")
        index = json.loads(z.read(INDEX))
        if index.get("source") != OLD or set(index.get("files", {})) != set(names) - {INDEX}:
            raise RuntimeError("Not a backup of the original Deep Shift test package.")
        total = 0
        result = {}
        for name in names:
            if name == INDEX:
                continue
            size = z.getinfo(name).file_size
            if not allowed(name) or not 0 < size <= MAX_FILE:
                raise RuntimeError(f"Invalid backup entry {name!r}.")
            total += size
            if total > MAX_TOTAL:
                raise RuntimeError("Backup exceeds conservative size bound.")
            data = z.read(name)
            if hashlib.sha256(data).hexdigest() != index["files"][name]:
                raise RuntimeError(f"Backup digest mismatch: {name}")
            result[name] = data
        if not result:
            raise RuntimeError("Backup empty.")
        return result

def restore(adb: str, path: Path) -> int:
    entries = load_backup(path)
    require_closed(adb, PREVIEW)
    if list_saves(adb, PREVIEW):
        raise RuntimeError("Preview already contains save data; refused to overwrite it.")
    # Never restore into OLD. noclobber protects against an unexpected race
    # with a newly created file. A partial failure leaves the old app and
    # the complete local backup intact; do not silently delete anything.
    for name, data in entries.items():
        dest = PurePosixPath("files") / name
        command = "umask 077; mkdir -p " + shlex.quote(str(dest.parent))
        command += " && (set -C; cat > " + shlex.quote(str(dest)) + ")"
        remote(adb, PREVIEW, command, data=data)
        if hashlib.sha256(read_save(adb, PREVIEW, name)).digest() != hashlib.sha256(data).digest():
            raise RuntimeError(f"Preview verification failed for {name}; original unchanged.")
    return len(entries)

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb", help="Path to Android platform-tools adb binary")
    parser.add_argument("--backup", type=Path, help="Local ZIP to create; must not exist")
    parser.add_argument("--restore-preview", type=Path, help="Existing verified ZIP; only empty Preview allowed")
    args = parser.parse_args()
    if bool(args.backup) == bool(args.restore_preview):
        parser.error("Choose exactly one of --backup or --restore-preview")
    try:
        if adb_run(args.adb, "get-state").stdout.strip() != b"device":
            raise RuntimeError("One authorized Android device must be connected.")
        if args.backup:
            count = backup(args.adb, args.backup)
            print(f"Backed up {count} files to {args.backup}. Original app unchanged.")
        else:
            count = restore(args.adb, args.restore_preview)
            print(f"Copied and verified {count} files to empty Preview. Original app unchanged.")
    except (OSError, RuntimeError, ValueError, zipfile.BadZipFile, subprocess.SubprocessError) as error:
        print(f"Stopped: {error}", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
