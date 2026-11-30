#!/usr/bin/env python3
"""Recordings for Sean to audition on the Sound board (#1350): a fetched pool's layer (tools/sounds/fetch.py's
pool.json, opened from the sounds workflow's sealed pool) cut to each recording's first clean shot, levelled to the
same peak, in OUT/NN.wav with OUT/list.json. Made-up, toy and badly clipped sounds are left out by their
descriptions and samples; `--keep=` (the numbers the first pass printed) narrows the list to real shots.

    python3 -I experiments/sound_lab/audition.py POOL_DIR LAYER OUT [--keep=1,2,5]
    python3 -I experiments/sound_lab/audition.py POOL_DIR LAYER,LAYER OUT --whole --labels=Cock,Cylinder
        (mechanical sounds: the whole action, its silence trimmed, up to 3 s; each labelled by its layer)
"""
import importlib.util, json, os, re, sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
spec = importlib.util.spec_from_file_location("r", os.path.join(ROOT, "experiments", "train_lab", "recordings.py"))
r = importlib.util.module_from_spec(spec); spec.loader.exec_module(r)
R = r.RATE
MADE = re.compile(r"synth|procedur|fl studio|created (in|with|using)|made (in|with|using)|artificial|toy|airsoft|nerf|laser|"
                  r"blaster|cap gun|bb gun|cartoon|8.?bit|retro|chiptune", re.I)
BAD = re.compile(r"synth|procedur|fl studio|created (in|with|using)|made (in|with|using)|artificial|toy|airsoft|nerf|laser|"
                 r"blaster|cap gun|bb gun|air rifle|air pistol|cartoon|8.?bit|retro|chiptune|silenc|suppress|reload|rack|pump|"
                 r"cock|shell|casing|empty|dry ?fire|holster", re.I)


def main():
    pool, layer, out = sys.argv[1:4]
    keep = next((set(int(k) for k in a.split("=", 1)[1].split(",")) for a in sys.argv if a.startswith("--keep=")), None)
    if keep is not None:
        L = [a for a in json.load(open(os.path.join(out, "list.json"))) if a["n"] in keep]
        json.dump(L, open(os.path.join(out, "list.json"), "w"), indent=1)
        print("kept", len(L)); return
    os.makedirs(out, exist_ok=True)
    p = json.load(open(os.path.join(pool, "pool.json")))
    L = []
    if "--whole" in sys.argv:
        labels = next((a.split("=", 1)[1].split(",") for a in sys.argv if a.startswith("--labels=")), [])
        for li, lay in enumerate(layer.split(",")):
            for x in p.get(lay, []):
                if MADE.search(x["name"] + " " + (x.get("description") or "")):
                    continue
                s = r.decode(os.path.join(pool, x["file"]))
                if len(s) < R * 0.03:
                    continue
                env = np.sqrt(np.convolve(s ** 2, np.ones(220) / 220, "same")); on = np.where(env > env.max() * 0.03)[0]
                a, b = max(0, on[0] - int(R * 0.01)), min(len(s), on[-1] + int(R * 0.05), on[0] + int(R * 3.0))
                c = s[a:b].copy(); fo = min(len(c) // 4, int(R * 0.05)); c[-fo:] *= r.fade(fo, "out")
                c = r.highpass(c, 60); c *= 0.89 / max(np.abs(c).max(), 1e-9)
                n = len(L) + 1
                r.write_wav(os.path.join(out, f"{n:02d}.wav"), c)
                tag = labels[li] if li < len(labels) else lay
                L.append({"n": n, "id": x["id"], "name": f"[{tag}] {x['name']}", "author": x["username"], "layer": lay,
                          "page": f"https://freesound.org/s/{x['id']}/", "licence": "CC0",
                          "about": re.sub(r"\s+", " ", x.get("description") or "")[:160], "file": f"{n:02d}.wav", "len": round(len(c) / R, 2)})
                print(n, L[-1]["name"][:60], "|", x["username"], L[-1]["len"])
        json.dump(L, open(os.path.join(out, "list.json"), "w"), indent=1)
        return
    for x in p[layer]:
        text = x["name"] + " " + (x.get("description") or "") + " " + " ".join(x.get("tags") or [])
        if BAD.search(x["name"] + " " + (x.get("description") or "")):
            continue
        s = r.decode(os.path.join(pool, x["file"]))
        if len(s) < R * 0.2 or int((np.abs(s) > 0.985).sum()) > 400:
            continue
        pk = np.abs(s).max(); i = max(0, int(np.argmax(np.abs(s) > pk * 0.3)) - int(R * 0.003))
        env = np.sqrt(np.convolve(s ** 2, np.ones(441) / 441, "same")); top = env[i:i + int(R * 0.05)].max()
        end = min(len(s), i + int(R * 2.4))
        for j in range(i + int(R * 0.3), end, 220):  # the next shot's rise ends this one
            if env[j] > top * 0.5 and env[j] - env[j - 1323] > top * 0.3:
                end = j - int(R * 0.01); break
        c = s[i:end].copy(); fo = min(len(c) // 3, int(R * 0.3)); c[-fo:] *= r.fade(fo, "out") ** 2
        c = r.highpass(c, 40); c *= 0.89 / max(np.abs(c).max(), 1e-9)
        n = len(L) + 1
        r.write_wav(os.path.join(out, f"{n:02d}.wav"), c)
        L.append({"n": n, "id": x["id"], "name": x["name"], "author": x["username"], "page": f"https://freesound.org/s/{x['id']}/",
                  "licence": "CC0", "about": re.sub(r"\s+", " ", x.get("description") or "")[:160], "file": f"{n:02d}.wav",
                  "len": round(len(c) / R, 2)})
        print(n, x["name"][:50], "|", x["username"], round(len(c) / R, 2), "|", L[-1]["about"][:60])
    json.dump(L, open(os.path.join(out, "list.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
