#!/usr/bin/env python3
"""Builds the Sound board's data (sounds_board.json) and its clips (mp3) from docs/sound/board/sounds.json, the sound
lab's renders (each take's `runs` directory: <scenario>/heard.wav and measures.json) and the recorded sets' credits
(experiments/sound_lab/gun_recordings.json, assets/audio/guns/sets.json). Run from the repo root:
    python3 docs/sound/board/build_sounds.py OUT_DIR     # OUT_DIR/sounds_board.json and OUT_DIR/clips/*.mp3 (not committed)
Then publish docs/sound/board/sounds_board.html with `files` mapping sounds_board.json and every clips/ file (#1350).

A card's `hash` is of what it plays (each take's clip bytes): Sean's pick stores the hash it was made on, so a pick
counts only while the sounds are as he heard them."""
import hashlib, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))


def load(p):
    return json.load(open(os.path.join(ROOT, p)))


def sources_of(set_key, gun):
    """The recordings a set's gun is cut from: [{title, author, licence, page}]."""
    if set_key == '0':
        return []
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
    measures = {}
    for t in spec['takes']:
        p = os.path.join(ROOT, t['runs'], 'measures.json')
        measures[t['key']] = json.load(open(p)) if os.path.exists(p) else {}
    cards = []
    for c in spec['cards']:
        h = hashlib.sha1()
        rows = []
        for w in spec['where']:
            scen = f"{c['scenario']}_{w['key']}"
            cells = []
            for t in spec['takes']:
                wav = os.path.join(ROOT, t['runs'], scen, 'heard.wav')
                clip = f"clips/{c['id']}.{w['key']}.{t['key']}.mp3"
                if os.path.exists(wav):
                    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-codec:a', 'libmp3lame', '-q:a', '2',
                                    os.path.join(out, clip)], check=True)
                    h.update(open(os.path.join(out, clip), 'rb').read())
                else:
                    clip = None
                ev = measures[t['key']].get('scenarios', {}).get(scen, {}).get('events', {})
                m = next(iter(ev.values()), {})
                cells.append({'take': t['key'], 'clip': clip,
                              'm': {k: m.get(k) for k in ('peak_dbfs', 'lufs_max', 'length_s', 'decay20_s', 'centroid_hz', 'bands_db')}})
            rows.append({'where': w['key'], 'label': w['label'], 'cells': cells})
        cards.append(dict(c, rows=rows, hash=h.hexdigest()[:12],
                          sources={t['key']: sources_of(t['key'], c.get('gun', '')) for t in spec['takes']}))
    data = {'takes': spec['takes'], 'cards': cards}
    json.dump(data, open(os.path.join(out, 'sounds_board.json'), 'w'), indent=1)
    print(f"{len(cards)} cards, {sum(1 for c in cards for r in c['rows'] for x in r['cells'] if x['clip'])} clips in {out}")


if __name__ == '__main__':
    main()
