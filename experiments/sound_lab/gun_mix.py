#!/usr/bin/env python3
"""The guns' own reports, mixed from layers of CC0 recordings (#1350; Sean, 2026-11-29: "too thin, too samey, needs
more of a crack and a big ol' fuck you"). A shot is layers, as the dynamite's blast is (#596):
    crack  the snap at the front: a close shot's first few ms, high-passed;
    body   the punch: a close shot's 80-800 Hz, often pitched down for weight;
    sub    the shove in the chest: the dynamite's recorded sub (assets/audio/blast/s1/sub.wav), pitched up, cut short;
    tail   what comes back: a rifle's echo off the trees, a shot rolling far off.
Each is a cut of a source (experiments/sound_lab/gun_recordings.json's sources, or a game file), filtered, pitched,
levelled and placed; the sum is driven into a soft clip (density: loud under the master's limiter) and set to the
mix's `rms_db`, its peak held under full scale. A mix's `takes` vary the shot (pitch, which crack, the tail's start) so
no two shots in a row sound alike. Mixes are experiments/sound_lab/gun_mixes.json; out: assets/audio/guns/<set>/...

    python3 -I experiments/sound_lab/gun_mix.py [MIX ...]       # every mix, or the named ones (e.g. m4/colt)
"""
import importlib.util
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
spec = importlib.util.spec_from_file_location("recordings", os.path.join(ROOT, "experiments", "train_lab", "recordings.py"))
rec = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rec)
RATE = rec.RATE
MIXES = os.path.join(HERE, "gun_mixes.json")
OUT = os.path.join(ROOT, "assets", "audio", "guns")
_cache = {}


def source(key):
    """A source's samples: a manifest source's file under build/gun_rec/src, or a game file (res path under ROOT)."""
    if key not in _cache:
        if key.startswith("assets/"):
            _cache[key] = rec.read_wav(os.path.join(ROOT, key))
        else:
            man = json.load(open(os.path.join(HERE, "gun_recordings.json")))
            _cache[key] = rec.decode(os.path.join(ROOT, man["src_dir"], man["sources"][key]["file"]))
    return _cache[key]


def kick(L):
    """The punch you feel (designed, not recorded: how a modern gunshot gets its weight): a sine falling from
    `f0` to `f1` Hz over `sweep` s, dying over `decay` s, with a 2 ms attack."""
    n = int(L["len"] * RATE)
    t = np.arange(n) / RATE
    f = L["f1"] + (L["f0"] - L["f1"]) * np.exp(-t / L.get("sweep", 0.03))
    s = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / L["decay"])
    a = int(RATE * 0.002)
    s[:a] *= np.linspace(0, 1, a)
    return s


def shelf(s, hz, db):
    """A high shelf: everything above `hz` up (or down) by `db`, a smooth octave's step."""
    F = np.fft.rfft(s)
    fr = np.fft.rfftfreq(len(s), 1.0 / RATE)
    g = np.clip(np.log2(np.maximum(fr, 1.0) / (hz / 2.0)), 0.0, 1.0)
    return np.fft.irfft(F * 10 ** (db * g / 20.0), len(s))


def layer(L, jit):
    if L["src"] == "kick":
        s = kick(L)
        s /= max(np.abs(s).max(), 1e-9)
        return s * 10 ** ((L.get("db", 0.0) + jit.get("db", {}).get(L["name"], 0.0)) / 20.0), int(L.get("delay", 0.0) * RATE)
    x = source(L["src"])
    a = int(L["at"] * RATE)
    s = x[a:a + int(L["len"] * RATE)].copy()
    p = L.get("pitch", 1.0) * jit.get("pitch", 1.0)
    if p != 1.0:  # slower is lower and longer
        s = np.interp(np.arange(0.0, len(s) - 1, p), np.arange(len(s)), s)
    if L.get("hp"):
        s = rec.highpass(s, L["hp"])
    if L.get("lp"):
        s = rec.lowpass(s, L["lp"])
    if L.get("shelf"):
        s = shelf(s, L["shelf"][0], L["shelf"][1])
    fi = max(1, int(RATE * L.get("fade_in", 0.001)))
    s[:fi] *= rec.fade(fi, "in")
    if L.get("decay"):  # cut it short: an exponential fall
        s *= np.exp(-np.arange(len(s)) / (RATE * L["decay"]))
    fo = min(len(s), int(RATE * L.get("tail", 0.05)))
    s[-fo:] *= rec.fade(fo, "out") ** 2
    s /= max(np.abs(s).max(), 1e-9)  # each layer to full scale, then its gain
    return s * 10 ** ((L.get("db", 0.0) + jit.get("db", {}).get(L["name"], 0.0)) / 20.0), int((L.get("delay", 0.0) + jit.get("delay", {}).get(L["name"], 0.0)) * RATE)


def mix_one(m, take):
    jit = take
    layers = []
    for L in m["layers"]:
        L = dict(L, **take.get("swap", {}).get(L["name"], {}))
        layers.append(layer(L, jit))
    n = max(len(s) + d for s, d in layers)
    out = np.zeros(n)
    for s, d in layers:
        out[d:d + len(s)] += s
    drive = m.get("drive", 1.0)
    if drive > 1.0:  # a soft clip: the peaks rounded, the body brought up (density)
        out = np.tanh(out * drive / max(np.abs(out).max(), 1e-9)) / np.tanh(drive)
    if m.get("limit_db"):  # a fast peak limiter: the spikes held down, the crack's shape kept (no clip)
        out /= max(np.abs(out).max(), 1e-9)
        thr = 10 ** (-m["limit_db"] / 20.0)
        w = max(1, int(RATE * 0.0015))  # look-ahead and hold: 1.5 ms
        a = np.abs(np.concatenate([out, np.zeros(w)]))
        held = np.array([a[i:i + w].max() for i in range(0, len(out))]) if len(out) < 4 * RATE else None
        g = np.minimum(1.0, thr / np.maximum(held, 1e-9))
        rel = np.exp(-1.0 / (RATE * 0.06))  # 60 ms release
        sm = np.empty_like(g); cur = 1.0
        for i, gi in enumerate(g):
            cur = gi if gi < cur else gi + (cur - gi) * rel
            sm[i] = cur
        out = out * sm
    target = 10 ** (m.get("rms_db", -16.0) / 20.0)
    out *= target / max(rec.rms_loud(out), 1e-9)
    pk = np.abs(out).max()
    if pk > rec.PEAK:
        out *= rec.PEAK / pk
    fo = int(RATE * 0.01)
    out[-fo:] *= rec.fade(fo, "out")
    return np.concatenate([np.zeros(int(RATE * rec.LEAD)), out])


def main(only):
    d = json.load(open(MIXES))
    for mid, m in d["mixes"].items():
        if only and mid not in only:
            continue
        for i, take in enumerate(m.get("takes", [{}])):
            s = mix_one(m, take)
            dest = os.path.join(OUT, f"{mid}_near_{i + 1}.wav")
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            rec.write_wav(dest, s)
            if not os.path.exists(dest + ".import"):
                open(dest + ".import", "w").write(rec.IMPORT)
            print("%-24s %5.2f s  rms %6.1f dB  peak %5.1f dB" % (f"{mid}_near_{i + 1}", len(s) / RATE,
                  20 * np.log10(rec.rms_loud(s) + 1e-9), 20 * np.log10(np.abs(s).max() + 1e-9)))


if __name__ == "__main__":
    main(set(sys.argv[1:]))
