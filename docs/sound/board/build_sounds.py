#!/usr/bin/env python3
"""Builds the Sound board's data (sounds_board.json) and its clips (mp3) from docs/sound/board/sounds.json: each card's
layers as the game holds them, the synthesised ones (tools/synth_dump.gd's WAVs in `synth_dir`) beside each recorded
set's (assets/audio/guns/sets.json), with each clip's numbers and each set's sources (gun_recordings.json). From the
repo root, after `godot --headless -s res://tools/synth_dump.gd -- --ids=report,report_big,report_rifle,rolling,rolling_big,rolling_rifle`:
    python3 docs/sound/board/build_sounds.py OUT_DIR     # OUT_DIR/sounds_board.json and OUT_DIR/clips/*.mp3 (not committed)
Then publish docs/sound/board/sounds_board.html with `files` mapping sounds_board.json and every clips/ file (#1350).

A card's `hash` is of what it plays (each file's bytes, not the renders): Sean's pick stores the hash it was made on, so a pick
counts only while the sounds are as he heard them."""
import hashlib, json, os, subprocess, sys, wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
GUNS = os.path.join(ROOT, 'assets', 'audio', 'guns')


def load(p):
    return json.load(open(os.path.join(ROOT, p)))


def numbers(path):
    """Peak and loudness (dBFS), length to 40 dB under its loudest, and how much of it is under 100 Hz."""
    with wave.open(path) as w:
        rate, ch = w.getframerate(), w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768.0
    x = x.reshape(-1, ch).mean(1)
    if len(x) > rate * 12:  # a lab render: the shot and its tail, not the town after
        x = x[:rate * 12]
    win = max(1, int(rate * 0.01))
    env = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, 'same'))
    top = env.max() + 1e-12
    on = np.where(env > top * 0.01)[0]
    length = (on[-1] - on[0]) / rate if len(on) else 0.0
    F = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1.0 / rate)
    w50 = int(rate * 0.05)
    k = max(1, len(x) // w50)
    r = np.sort(np.sqrt(np.mean(x[:k * w50].reshape(k, w50) ** 2, axis=1)))[k // 2:]
    return {'peak_db': round(20 * np.log10(np.abs(x).max() + 1e-12), 1),
            'rms_db': round(20 * np.log10(np.sqrt(np.mean(r ** 2)) + 1e-12), 1),
            'length_s': round(float(length), 2),
            'bass_pct': round(100 * F[fr < 100].sum() / (F.sum() + 1e-12))}


def sources_of(set_key, gun):
    man = load('experiments/sound_lab/gun_recordings.json')
    files = load('assets/audio/guns/sets.json')['sets'].get(set_key, {}).get('guns', {}).get(gun, {})
    ids = {f[:-4] for layer in files.values() for f in layer}
    out, seen = [], set()
    for c in man['cuts']:
        if c['id'] in ids and c['src'] not in seen:
            seen.add(c['src'])
            s = man['sources'][c['src']]
            out.append({k: s[k] for k in ('title', 'author', 'licence', 'page')})
    return out


def main():
    out = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.join(out, 'clips'), exist_ok=True)
    spec = json.load(open(os.path.join(HERE, 'sounds.json')))
    sets = load('assets/audio/guns/sets.json')['sets']
    synth = os.path.join(ROOT, spec['synth_dir'])
    cards = []
    for c in spec['cards']:
        h = hashlib.sha1()
        rows = []
        for r in spec['rows']:
            cells = []
            for t in spec['takes']:
                src, note = None, ''
                if t['key'] == '0':
                    if r['n'] == 0:
                        src = os.path.join(synth, c['synth'][r['layer']] + '.wav')
                    else:
                        note = 'the same sound every shot'
                else:
                    files = sets.get(t['key'], {}).get('guns', {}).get(c['gun'], {}).get(r['layer'], [])
                    if r['n'] < len(files):
                        src = os.path.join(GUNS, files[r['n']])
                    elif r['layer'] == 'far':
                        note = 'none: the synthesised roll plays'
                    elif files:
                        note = 'one take: it repeats'
                cell = {'take': t['key'], 'clip': None, 'note': note, 'm': None}
                if src and os.path.exists(src):
                    clip = f"clips/{c['id']}.{r['key']}.{t['key']}.mp3"
                    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-codec:a', 'libmp3lame', '-q:a', '2',
                                    os.path.join(out, clip)], check=True)
                    h.update(open(src, 'rb').read())
                    cell.update(clip=clip, m=numbers(src))
                cells.append(cell)
            rows.append({'row': r['key'], 'label': r['label'], 'cells': cells})
        heard = []
        for w in spec.get('where', []):
            scen = f"{c['scenario']}_{w['key']}"
            cells = []
            for t in spec['takes']:
                wav = os.path.join(ROOT, t['runs'], scen, 'heard.wav')
                cell = {'take': t['key'], 'clip': None, 'note': 'still rendering', 'm': None}
                if os.path.exists(wav):
                    clip = f"clips/{c['id']}.{w['key']}.{t['key']}.mp3"
                    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-codec:a', 'libmp3lame', '-q:a', '2',
                                    os.path.join(out, clip)], check=True)
                    cell.update(clip=clip, note='', m=numbers(wav))
                cells.append(cell)
            heard.append({'row': w['key'], 'label': w['label'], 'cells': cells})
        cards.append(dict(c, rows=rows, heard=heard, hash=h.hexdigest()[:12],
                          sources={t['key']: sources_of(t['key'], c['gun']) for t in spec['takes'] if t['key'] != '0'}))
    json.dump({'takes': spec['takes'], 'cards': cards}, open(os.path.join(out, 'sounds_board.json'), 'w'), indent=1)
    print(f"{len(cards)} cards, {sum(1 for c in cards for r in c['rows'] for x in r['cells'] if x['clip'])} clips in {out}")


if __name__ == '__main__':
    main()
