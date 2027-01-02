"""Lighting 11, SaltCreekEngine 4f67faf, Western 9283. Keep game and report private."""
import base64, hashlib, json, os, shutil, subprocess, tempfile, zipfile
from pathlib import Path
from statistics import mean
here=Path(__file__).resolve().parent
dest=Path(os.environ["LAB_FILM_OUT"]).resolve()
godot=os.environ["GODOT"]

def package(work):
    raw=work/"review.zip"
    with zipfile.ZipFile(raw,"w",zipfile.ZIP_DEFLATED,compresslevel=1) as z:
        for lane in work.glob("*-*"):
            for name in ["console.log","engine.log","run.json","bar.jpg","wall.jpg","open.jpg","return.jpg"]:
                f=lane/name
                if f.is_file():
                    z.write(f,lane.name+"/"+name)
    cert=str(here/"review.pem")
    for cipher in ["-aes-256-gcm","-aes-256-cbc"]:
        p=subprocess.run(["openssl","cms","-encrypt","-binary","-outform","DER",cipher,"-in",str(raw),cert],
                         stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        if p.returncode==0 and p.stdout:
            break
    else:
        raise RuntimeError("Could not encrypt review")
    # Stay beneath the workflow's text limit. No plaintext images or raw rows leave the pod.
    payload=base64.b64encode(p.stdout)
    count=0
    for start in range(0,len(payload),180000):
        (dest/("review-%03d.txt"%count)).write_bytes(payload[start:start+180000])
        count+=1
    (dest/"review-index.json").write_text(json.dumps(dict(chunks=count,sha256=hashlib.sha256(p.stdout).hexdigest())))

def lane(work, key):
    d=work/key
    d.mkdir()
    part,mode=key.split("-")
    env=dict(os.environ,GATE_OUTPUT=str(d),GATE_TIME=part,GATE_MODE=mode,GATE_CHECK="0")
    for k in ("XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_CACHE_HOME"):
        env[k]=str(d/k)
    cmd=[godot,"--path",str(Path.cwd()),"--script",str(work/"gate/gate.gd"),"--log-file",str(d/"engine.log"),
         "--windowed","--resolution","1920x1080","--rendering-driver","vulkan","--audio-driver","Dummy",
         "--disable-vsync","--fixed-fps","60","--quit-after","4500","--","--deterministic","--region=saloon,30",
         "--no-folk","--town-seed=1882","--light-look=game","--room-light=on"]
    with (d/"console.log").open("wb") as out:
        p=subprocess.run(cmd,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=510)
    console=(d/"console.log").read_text(errors="replace")
    if p.returncode or "GATE COMPLETE" not in console:
        print("RESULT",key,"failed",p.returncode,[l[:120] for l in console.splitlines() if "Gate failed" in l])
        return False
    r=json.loads((d/"run.json").read_text())
    if "nvidia" not in r["gpu"].lower() or "vulkan" not in console.lower() or r["size"]!=[1920,1080] or len(r["frames"])!=240:
        print("RESULT device or route failed")
        return False
    print("RESULT", key, r["gpu"],"intact mean ms",round(mean(f["frame_ms"] for f in r["frames"][:120]),3),flush=True)
    return True

def main():
    subprocess.run(["nvidia-smi","--query-gpu=name","--format=csv,noheader"],check=True)
    with tempfile.TemporaryDirectory(prefix="gate11_") as tmp:
        work=Path(tmp)
        for f in (here/"sources").glob("*/*.txt"):
            dst=work/f.parent.name/f.stem
            dst.parent.mkdir(exist_ok=True)
            shutil.copyfile(f,dst)
        try:
            for key in ["day-western","day-lab","lamps-lab","lamps-western"]:
                if not lane(work,key):
                    return 1
        finally:
            package(work)
    return 0
if __name__=="__main__":
    raise SystemExit(main())
