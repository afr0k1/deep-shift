"""Private release-QA snapshots. Never accept a source profile from the CLI."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile

DATA = Path("godot/app_userdata/Deep Shift")
SLOT = re.compile(r"[a-z][a-z0-9_-]*\.rrs\Z")

def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024*1024), b""):
            h.update(chunk)
    return h.hexdigest()

def safe(path):
    if ".." in path.parts or path.absolute() != path.resolve():
        raise ValueError(f"Refusing parent traversal or symlink: {path}")
    return path.absolute()

def private(path):
    s = path.lstat()
    if not stat.S_ISDIR(s.st_mode) or s.st_uid != os.getuid() or s.st_mode & 0o077:
        raise ValueError(f"Expected a private owner-only QA directory: {path}")

def regular(path):
    s = path.lstat()
    if not stat.S_ISREG(s.st_mode) or s.st_nlink != 1 or s.st_uid != os.getuid():
        raise ValueError(f"Unsafe QA file: {path}")
    return path

def output(path, resume):
    path = safe(path)
    # Never place the archive inside an actual Godot data tree.
    if "app_userdata" in path.parts or path.name in ("godot","mission_checkpoints"):
        raise ValueError("Choose a dedicated QA output, not a game-data directory")
    if not resume:
        path.mkdir(mode=0o700,parents=False,exist_ok=False)
    private(path)
    return path

def sync_dir(p):
    fd=os.open(p,os.O_RDONLY|os.O_DIRECTORY)
    try: os.fsync(fd)
    finally: os.close(fd)

def atomic_json(path, data):
    with tempfile.NamedTemporaryFile(mode="w",dir=path.parent,encoding="utf-8",delete=False) as f:
        json.dump(data,f,ensure_ascii=False,indent=2);f.flush();os.fsync(f.fileno())
    os.replace(f.name,path);sync_dir(path.parent)

def files(folder, strict=False):
    safe(folder)
    if not folder.exists(): return {}
    result={}
    for p in folder.iterdir():
        if p.name in ("campaign.cfg","mission_save.rrs"):
            result[p.name]=regular(p)
        elif p.name=="mission_checkpoints":
            if not safe(p).is_dir(): raise ValueError("Invalid checkpoints directory")
            for slot in p.iterdir():
                if not SLOT.fullmatch(slot.name): raise ValueError("Unexpected checkpoint entry")
                result[f"mission_checkpoints/{slot.name}"]=regular(slot)
        elif strict: raise ValueError("Unexpected file in QA snapshot")
    return result

def seal(out, profile):
    # A complete immutable directory is published by a single report.json rename.
    # An interrupted seal may leave an unreferenced directory, never a partial recovery point.
    dst=Path(tempfile.mkdtemp(prefix="snapshot-",dir=out))
    hashes={}
    for key,p in files(profile/DATA).items():
        target=dst/key;target.parent.mkdir(exist_ok=True)
        with p.open("rb") as src,target.open("xb") as f:
            shutil.copyfileobj(src,f);f.flush();os.fsync(f.fileno())
        hashes[key]=digest(target)
    if (dst/"mission_checkpoints").exists():sync_dir(dst/"mission_checkpoints")
    sync_dir(dst);sync_dir(out)
    return {"folder":dst.name,"files":hashes}

def restore(out, profile, point):
    if not re.fullmatch(r"snapshot-[a-zA-Z0-9_-]+",point["folder"]):
        raise ValueError("Invalid snapshot reference")
    folder=safe(out/point["folder"]);private(folder)
    real=files(folder,strict=True)
    if {k:digest(v) for k,v in real.items()}!=point["files"]:
        raise ValueError("Snapshot hash mismatch; refusing resume")
    for k,p in real.items():
        dest=profile/DATA/k;dest.parent.mkdir(parents=True,exist_ok=True)
        with p.open("rb") as src,dest.open("xb") as f:shutil.copyfileobj(src,f)
