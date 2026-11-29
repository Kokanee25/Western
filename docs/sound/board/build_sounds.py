#!/usr/bin/env python3
"""Builds the Sound board's data (sounds_board.json) and its clips (mp3) from docs/sound/board/sounds.json (#1350).
A card is one sound; a version (a take of `takes`) holds its close shots as the game holds them (the synthesised one
from tools/synth_dump.gd's WAVs in `synth_dir`, a set's from assets/audio/guns/sets.json), its far roll, and the whole
game's sound heard from each `where` (the sound lab's renders under the take's `runs`, where they exist). From the repo
root, after `godot --headless -s res://tools/synth_dump.gd -- --ids=report,report_big,report_rifle,rolling,rolling_big,rolling_rifle`:
    python3 docs/sound/board/build_sounds.py OUT_DIR     # OUT_DIR/sounds_board.json and OUT_DIR/clips/*.mp3 (not committed)
Then publish docs/sound/board/sounds_board.html with `files` mapping sounds_board.json and every clips/ file.

A version's `hash` is of its files (not the renders): Sean's pick stores the hash it was made on, so a pick counts
only while the sound is as he heard it."""
import hashlib, json, os, subprocess, sys, wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
GUNS = os.path.join(ROOT, 'assets', 'audio', 'guns')


def load(p):
    return json.load(open(os.path.join(ROOT, p)))


def numbers(path):
    """Peak and loudness (dBFS), length to 40 dB under its loudest, and the share of it under 100 Hz."""
    with wave.open(path) as w:
        rate, ch = w.getframerate(), w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768.0
    x = x.reshape(-1, ch).mean(1)
    if len(x) > rate * 12:  # a lab render: the shot and its tail, not the town after
        x = x[:rate * 12]
    win = max(1, int(rate * 0.01))
    env = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, 'same'))
    on = np.where(env > (env.max() + 1e-12) * 0.01)[0]
    F = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1.0 / rate)
    w50 = int(rate * 0.05)
    k = max(1, len(x) // w50)
    r = np.sort(np.sqrt(np.mean(x[:k * w50].reshape(k, w50) ** 2, axis=1)))[k // 2:]
    return {'peak_db': round(float(20 * np.log10(np.abs(x).max() + 1e-12)), 1),
            'rms_db': round(float(20 * np.log10(np.sqrt(np.mean(r ** 2)) + 1e-12)), 1),
            'length_s': round(float((on[-1] - on[0]) / rate) if len(on) else 0.0, 2),
            'bass_pct': int(round(100 * F[fr < 100].sum() / (F.sum() + 1e-12)))}


def sources_of(set_key, gun):
    """The recordings a set's gun is made from: cut (gun_recordings.json) or mixed (gun_mixes.json)."""
    if set_key == '0':
        return []
    man = load('experiments/sound_lab/gun_recordings.json')
    mixes = load('experiments/sound_lab/gun_mixes.json')['mixes']
    files = load('assets/audio/guns/sets.json')['sets'].get(set_key, {}).get('guns', {}).get(gun, {})
    srcs = []
    for layer in files.values():
        for f in layer:
            stem = f[:-4]
            mix = mixes.get(stem.rsplit('_near_', 1)[0])
            if mix:
                srcs += [l['src'] for l in mix['layers']]
            srcs += [c['src'] for c in man['cuts'] if c['id'] == stem]
    out, seen = [], set()
    for s in srcs:
        if s in seen:
            continue
        seen.add(s)
        if s.startswith('assets/audio/blast/'):
            out.append({'title': 'the dynamite’s recorded ' + os.path.basename(s)[:-4] + ' (dynamite explosion in the mountain)',
                        'author': 'felixblume', 'licence': 'CC0', 'page': 'https://freesound.org/s/251401/'})
        elif s in man['sources']:
            out.append({k: man['sources'][s][k] for k in ('title', 'author', 'licence', 'page')})
    return out


def mp3(src, out, clip):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-codec:a', 'libmp3lame', '-q:a', '2',
                    os.path.join(out, clip)], check=True)


def main():
    out = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.join(out, 'clips'), exist_ok=True)
    spec = json.load(open(os.path.join(HERE, 'sounds.json')))
    sets = load('assets/audio/guns/sets.json')['sets']
    synth = os.path.join(ROOT, spec['synth_dir'])
    cards, n = [], 0
    for c in spec['cards']:
        if c.get('audition'):  # recordings to audition (not in the game): one shot each, liked or not
            versions = []
            for i, a in enumerate(json.load(open(os.path.join(ROOT, c['audition'])))):
                src = os.path.join(os.path.dirname(os.path.join(ROOT, c['audition'])), a['file'])
                clip = f"clips/{c['id']}.{a['n']:02d}.mp3"
                mp3(src, out, clip); n += 1
                versions.append({'key': f"a{a['n']}", 'label': f"{i + 1}. {a['name']}", 'about': a['about'], 'earlier': False,
                                 'close': [clip], 'far': None, 'places': {}, 'm': numbers(src), 'hash': str(a['id']),
                                 'sources': [{k: a[k] for k in ('author', 'licence', 'page')} | {'title': a['name']}]})
            cards.append({k: c[k] for k in ('id', 'group', 'title', 'about')} | {'versions': versions, 'audition': True})
            continue
        versions = []
        for t in spec['takes']:
            if t['key'] == '0':
                near = [os.path.join(synth, c['synth']['near'] + '.wav')]
                far = os.path.join(synth, c['synth']['far'] + '.wav')
            else:
                g = sets.get(t['key'], {}).get('guns', {}).get(c['gun'], {})
                near = [os.path.join(GUNS, f) for f in g.get('near', [])]
                far = os.path.join(GUNS, g['far'][0]) if g.get('far') else os.path.join(synth, c['synth']['far'] + '.wav')
            h = hashlib.sha1()
            v = {'key': t['key'], 'label': t['label'], 'about': t.get('about', ''), 'earlier': bool(t.get('earlier')),
                 'close': [], 'far': None, 'places': {}, 'm': None, 'sources': sources_of(t['key'], c['gun'])}
            for i, f in enumerate(near):
                clip = f"clips/{c['id']}.{t['key']}.close{i + 1}.mp3"
                mp3(f, out, clip); h.update(open(f, 'rb').read()); v['close'].append(clip); n += 1
            if near:
                v['m'] = numbers(near[0])
            if os.path.exists(far):
                clip = f"clips/{c['id']}.{t['key']}.far.mp3"
                mp3(far, out, clip); h.update(open(far, 'rb').read()); v['far'] = clip; n += 1
            for w in spec['where']:
                wav = os.path.join(ROOT, t['runs'], f"{c['scenario']}_{w['key']}", 'heard.wav')
                if os.path.exists(wav):
                    clip = f"clips/{c['id']}.{t['key']}.{w['key']}.mp3"
                    mp3(wav, out, clip); v['places'][w['key']] = clip; n += 1
            v['hash'] = h.hexdigest()[:12]
            versions.append(v)
        cards.append({k: c[k] for k in ('id', 'group', 'title', 'about')} | {'versions': versions})
    json.dump({'where': spec['where'], 'cards': cards}, open(os.path.join(out, 'sounds_board.json'), 'w'), indent=1)
    print(f"{len(cards)} cards, {n} clips in {out}")


if __name__ == '__main__':
    main()
