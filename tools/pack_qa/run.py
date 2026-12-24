"""QA for the distributed Deep Shift PCK. No third-party Python packages."""
import argparse
import hashlib
import fcntl
import signal
import durable
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

MAIN = """m03_standard_camera_playthrough m04_standard_camera_air m05_standard_camera_hold_up
m06_screen_recovery_route m07_standard_camera_dry_search m08_standard_camera_rescue
m09_standard_camera_recovery_playthrough m10_depot_screen_playthrough m11_standard_camera_playthrough
m12_screen_scout_audio m13_m15_screen_stock_routes m14_standard_camera_routes m13_m15_screen_stock_routes
m16_screen_ice_route m17_m19_standard_camera_routes m18_standard_camera_hq m17_m19_standard_camera_routes
m20_standard_camera_playthrough m21_standard_camera_recovery m22_standard_camera_detour
m23_standard_camera_playthrough m24_north_bank_screen_playthrough m25_standard_camera_finale""".split()
LESSONS = ["t01_t03_first_shift_screen","t04_standard_camera_lesson","t05_standard_camera_lesson"] + ["t06_t08_standard_lesson_routes"]*3
EXTRA = {"m15":["ice"],"m17":["m17"],"m19":["ferry"],"m25":["--first","--campaign-only"],
         "t03":["--t03-only"],**{f"t0{i}":[f"t0{i}"] for i in [6,7,8]}}
BAD = re.compile(r"SCRIPT ERROR|Parse Error|Assertion failed|^ERROR: (?!\d+ resources still in use at exit)",re.M)

def stage_operator(src, tests, dst):
    """Only copy the selected test inheritance chain. Every game preload stays res:// in the pack."""
    src=src.resolve()
    out=dst/src.relative_to(tests)
    if out.exists():return out
    code=src.read_text(encoding="utf-8")
    match=re.search(r'^extends\s+"([^"]+)"',code,re.M)
    if match:
        name=match[1]
        parent=tests/name[12:] if name.startswith("res://tests/") else src.parent/name
        absolute=stage_operator(parent,tests,dst)
        code=code[:match.start(1)]+absolute.as_posix()+code[match.end(1):]
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(code,encoding="utf-8")
    return out

def marks(profile):
    p=profile/"godot/app_userdata/Deep Shift/campaign.cfg"
    if not p.exists():return []
    # Godot Variant dictionaries for the persistent crew span unrelated, unindented
    # lines. This is not INI. Read just the one-line roster of earned mission IDs.
    section = None
    for line in p.read_text(encoding="utf-8").splitlines():
        if line.startswith("[") and line.endswith("]"): section=line
        if section == "[campaign]" and line.startswith("completed="):
            value=json.loads(line.partition("=")[2])
            if not isinstance(value,list) or not all(isinstance(x,str) for x in value):
                raise ValueError("Invalid campaign marks")
            return value
    raise ValueError("Missing campaign completion list")

def old_slots(profile, completed):
    folder=profile/"godot/app_userdata/Deep Shift/mission_checkpoints"
    return {f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in folder.glob("*.rrs") if f.stem in completed}

def run():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--pack",type=Path,required=True)
    cli.add_argument("--output",type=Path,required=True,help="New directory for screenshots, logs and manifest")
    cli.add_argument("--scope",choices=["smoke","campaign","all"],default="smoke")
    cli.add_argument("--godot",default="godot")
    cli.add_argument("--timeout",type=int,default=300,help="Seconds per stage")
    mode=cli.add_mutually_exclusive_group()
    mode.add_argument("--durable",action="store_true",help="Checkpoint verified stages under a new private output")
    mode.add_argument("--resume",action="store_true",help="Restore only a verified checkpoint from this QA output")
    cli.add_argument("--stop-after",metavar="STAGE",help="Pause deliberately after this verified stage (durable mode)")
    a=cli.parse_args()
    persistent=a.durable or a.resume
    if not sys.platform.startswith("linux") or not os.environ.get("DISPLAY"):
        cli.error("An active Linux X11 display is required. Native Windows isolation is not verified.")
    exe=shutil.which(a.godot)
    if not exe:cli.error("Godot 4.8 Standard executable not found")
    pack=a.pack.resolve(strict=True)
    if a.stop_after and not persistent:cli.error("--stop-after requires --durable or --resume")
    if persistent:
        out=durable.output(a.output,a.resume)
        lock=os.open(out,os.O_RDONLY|os.O_DIRECTORY)
        fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)  # kernel releases on exit
    else:
        out=a.output.resolve();out.mkdir(parents=True,exist_ok=False)
    tests=Path(__file__).resolve().parents[2]/"tests"
    report={"scope":a.scope,"pack_sha256":hashlib.sha256(pack.read_bytes()).hexdigest(),"steps":[]}
    def record():
        durable.atomic_json(out/"report.json",report)
    with tempfile.TemporaryDirectory(prefix="deep-shift-pack-") as temp:
        w=Path(temp);profile=w/"data"; home=w/"home";home.mkdir()
        # Keep X authority for this display if it was implicitly resolved from the original HOME.
        env={k:v for k,v in os.environ.items() if not k.startswith("DEEP_SHIFT_TEST_")};env["XAUTHORITY"]=str(Path(env.get("XAUTHORITY",Path.home()/".Xauthority")).absolute())
        env.update(HOME=str(home),XDG_DATA_HOME=str(profile),XDG_CONFIG_HOME=str(w/"config"),
                   XDG_CACHE_HOME=str(w/"cache"),XDG_STATE_HOME=str(w/"state"))
        base=[exe,"--main-pack",str(pack),"--display-driver","x11","--rendering-method","gl_compatibility",
              "--resolution","1280x720","--audio-driver","Dummy"]
        plan=[]
        def stage(label,script,args,expected,marker):
            plan.append((label,script,args,list(expected),marker))
        audit=Path(__file__).with_name("audit.gd").resolve()
        expected=[]
        def cold(label,resume=None):
            stage(label,audit,[",".join(expected) or "-",None]+([resume] if resume else []),expected,"PACK_AUDIT_OK")
        cold("fresh")
        op=lambda name: stage_operator(tests/(name+".gd"),tests,w/"operators")
        for letter,earned in zip("abcdef",[[],["t01"],["t02"],["m01"],["m02"],[]]):
            expected+=earned
            stage("start-"+letter,op("newcomer_process_route"),[letter,None],expected,"NEWCOMER_PHASE_OK "+letter)
        for n,name in enumerate(MAIN,3):
            mid=f"m{n:02}";expected.append(mid)
            stage(mid,op(name),EXTRA.get(mid,[])+["--earned-profile",None],expected,None)
            if a.scope=="smoke":
                cold("smoke-cold","m02");break
        if a.scope!="smoke":cold("campaign-cold","m25")
        if a.scope=="all":
            for n,name in enumerate(LESSONS,3):
                mid=f"t{n:02}";expected.append(mid)
                stage(mid,op(name),EXTRA.get(mid,[])+["--earned-profile",None],expected,None)
            cold("all-cold","t08")

        labels=[x[0] for x in plan]
        if a.stop_after and a.stop_after not in labels:cli.error("No such stage: "+a.stop_after)
        signature={"format":1,"pack":report["pack_sha256"],"godot":durable.digest(Path(exe).resolve()),
                   "audit":durable.digest(audit),"runner":durable.digest(Path(__file__)),
                   "snapshot_code":durable.digest(Path(durable.__file__)),"engine_args":base[3:],
                   "scope":a.scope,"plan":[[label,script.name,args,e,m] for label,script,args,e,m in plan],
                   "operators":{}}
        # Hash original inputs, not staged extensions containing a random temporary path.
        for f in (w/"operators").rglob("*.gd"):
            key=f.relative_to(w/"operators");signature["operators"][str(key)]=durable.digest(tests/key)
        start=0
        if a.resume:
            report=json.loads(durable.regular(out/"report.json").read_text(encoding="utf-8"))
            if report.get("durable_inputs")!=signature:raise ValueError("Release QA inputs differ; refusing resume")
            wins=[s["stage"] for s in report["steps"] if s["ok"] and not s.get("resume_probe")]
            start=len(wins)
            if wins!=labels[:start]:raise ValueError("Invalid stage history")
            if start:
                durable.restore(out,profile,report["snapshot"])
                if marks(profile)!=plan[start-1][3]:raise ValueError("Restored roster differs")
        elif persistent:report["durable_inputs"]=signature
        record()
        def execute(label,script,args,expected,marker,probe=False):
            d=(Path(tempfile.mkdtemp(prefix=label+"-",dir=out)) if persistent else out/label)
            if not persistent:d.mkdir()
            log=d/"engine.log";before=marks(profile);previous=old_slots(profile,before)
            cmd=base+["--script",str(script),"--"]+[str(d) if x is None else x for x in args]
            event=dict(stage=label,before=before,after=None,unchanged_checkpoints=sorted(previous),
                       log=str(log.relative_to(out)),ok=False,returncode=None,signal=None,timeout=False)
            if probe:event["resume_probe"]=True
            try:
                with log.open("wb") as stream:
                    proc=subprocess.Popen(cmd,cwd=w,env=env,stdout=stream,stderr=subprocess.STDOUT)
                    try:proc.wait(timeout=a.timeout)
                    except subprocess.TimeoutExpired:
                        event["timeout"]=True;proc.kill();proc.wait()
                    except BaseException:
                        if proc.poll() is None:proc.kill()
                        proc.wait();raise
                    finally:
                        event["returncode"]=proc.returncode
                        if proc.returncode is not None and proc.returncode<0:
                            event["signal"]=signal.Signals(-proc.returncode).name
                words=log.read_text(encoding="utf-8",errors="replace")
                event["after"]=marks(profile)
                ok=(not event["timeout"] and proc.returncode==0 and not BAD.search(words)
                    and (not marker or marker in words) and event["after"]==expected
                    and previous==old_slots(profile,before))
                if ok and persistent and not probe:report["snapshot"]=durable.seal(out,profile)
                event["ok"]=ok
            finally:
                report["steps"].append(event);record()
            if not event["ok"]:raise RuntimeError(f"{label} failed; see {log}")
            print(f"{label}: {len(expected)}/33",flush=True)
        if a.resume and start:
            e=plan[start-1][3]
            execute("resume-cold",audit,[",".join(e) or "-",None],e,"PACK_AUDIT_OK",True)
        for step in plan[start:]:
            execute(*step)
            if step[0]==a.stop_after:break

if __name__=="__main__":
    run()
