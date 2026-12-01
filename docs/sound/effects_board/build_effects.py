#!/usr/bin/env python3
"""Builds the Sound effects board's data and clips (#1381) from docs/sound/effects_board/effects.json.

A tab is a kind of sound (steps, bodies and things landing, ...); a sound in it shows the game's code-made
version first (SynthSounds' ids, dumped by dump_synth.gd) and then the recordings to audition: the Freesound
pool's candidates for its `layers` (CC0; fetched by .github/workflows/sounds_effects.yml and opened with
tools/sounds/pool_key.sh open). Every clip is levelled to the same peak (-3 dBFS) so Sean compares the sound,
not the volume, and a long recording is cut to its first CUT_S seconds with a fade. From the repo root:

    godot --headless -s res://docs/sound/effects_board/dump_synth.gd -- --out=build/effects_board/synth
    python3 docs/sound/effects_board/build_effects.py --pool=POOL_DIR --synth=build/effects_board/synth OUT_DIR

OUT_DIR/effects_board.json and OUT_DIR/clips/*.mp3 are published with effects_board.html (`files`), not
committed (Freesound's terms: no copies of its content outside the game). The candidates' records (no audio)
go to docs/sound/effects_board/candidates.json, committed: every card's source, author and licence.
A like is saved in the page's db as likes/<sound>.<key>; the key is the Freesound id (or `game`)."""
import argparse
import json
import os
import re
import subprocess
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
CUT_S = 12.0        # a long recording (a walk across a room) is cut to this many seconds
PEAK_DB = -3.0      # every clip's peak, for the audition only
MAX_PER_SOUND = 16  # candidates a sound shows (the issue asks for 10-20 a tab's sound)
LICENCE = {'http://creativecommons.org/publicdomain/zero/1.0/': 'CC0',
           'https://creativecommons.org/publicdomain/zero/1.0/': 'CC0'}


def numbers(path):
    """Peak and loudness (dBFS) and length to 40 dB under its loudest, of a 16-bit WAV."""
    with wave.open(path) as w:
        rate, ch = w.getframerate(), w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768.0
    x = x.reshape(-1, ch).mean(1)
    win = max(1, int(rate * 0.01))
    env = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, 'same'))
    on = np.where(env > (env.max() + 1e-12) * 0.01)[0]
    return {'peak_db': round(float(20 * np.log10(np.abs(x).max() + 1e-12)), 1),
            'rms_db': round(float(20 * np.log10(np.sqrt(np.mean(x[on[0]:on[-1] + 1] ** 2)) + 1e-12)) if len(on) else -99.0, 1),
            'length_s': round(float((on[-1] - on[0]) / rate) if len(on) else 0.0, 2)}


def to_wav(src, dst, cut):
    """src (any format) -> 44.1 kHz mono 16-bit WAV, cut to `cut` s with a 0.3 s fade if longer."""
    dur = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', src],
                               capture_output=True, text=True).stdout.strip() or 0)
    af = ['aresample=44100']
    if dur > cut:
        af.append(f'afade=t=out:st={cut - 0.3:.2f}:d=0.3')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-t', f'{cut:.2f}', '-ac', '1', '-af', ','.join(af),
                    '-c:a', 'pcm_s16le', dst], check=True)
    return round(dur, 2)


def bus_filter(bus):
    """The ffmpeg filter that stands in for a GameAudio bus's wall effects (Muffled: a low-pass at wall_cutoff_hz and
    wall_db, read from src/audio/sound_tuning.gd). Godot's filter isn't ffmpeg's: close, not the same."""
    if bus != 'Muffled':
        raise SystemExit(f'unknown synth_bus {bus}')
    k = dict(re.findall(r'@export var (wall_cutoff_hz|wall_db) := (-?[0-9.]+)', open(os.path.join(ROOT, 'src', 'audio', 'sound_tuning.gd')).read()))
    return f"lowpass=f={float(k['wall_cutoff_hz']):.0f},volume={float(k['wall_db']):.1f}dB"


def to_mp3(wav, out, clip):
    """Level the WAV's peak to PEAK_DB and write it as an MP3 clip."""
    gain = PEAK_DB - numbers(wav)['peak_db']
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-af', f'volume={gain:.2f}dB', '-codec:a', 'libmp3lame',
                    '-q:a', '3', os.path.join(out, clip)], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('--pool', required=True, help='the opened pool: pool.json and <layer>/<id>.ogg')
    ap.add_argument('--synth', default=os.path.join(ROOT, 'build', 'effects_board', 'synth'))
    a = ap.parse_args()
    out = os.path.abspath(a.out)
    tmp = os.path.join(out, 'wav')
    os.makedirs(os.path.join(out, 'clips'), exist_ok=True)
    os.makedirs(tmp, exist_ok=True)
    spec = json.load(open(os.path.join(HERE, 'effects.json')))
    pool = json.load(open(os.path.join(a.pool, 'pool.json')))
    tabs, records, n = [], {}, 0
    for t in spec['tabs']:
        sounds = []
        for s in t['sounds']:
            versions = []
            if s['synth']:
                clips = []
                for sid in s['synth']:
                    clip = f"clips/{s['id']}.game.{sid}.mp3"
                    src = os.path.join(a.synth, sid + '.wav')
                    if s.get('synth_bus'):  # heard through a floor or wall: the bus's filter first
                        heard = os.path.join(tmp, f"{s['id']}.{sid}.wav")
                        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-af', bus_filter(s['synth_bus']),
                                        '-c:a', 'pcm_s16le', heard], check=True)
                        src = heard
                    to_mp3(src, out, clip); clips.append(clip); n += 1
                versions.append({'key': 'game', 'label': 'In the game now', 'game': True, 'clips': clips,
                                 'about': 'Made in code (SynthSounds: ' + ', '.join(s['synth']) + ')' +
                                          (', played in turn' if len(clips) > 1 else '') +
                                          (f", heard through the {s['synth_bus']} bus ({bus_filter(s['synth_bus'])})" if s.get('synth_bus') else ''),
                                 'm': numbers(os.path.join(a.synth, s['synth'][0] + '.wav')), 'source': None})
            cands = []
            for layer in s['layers']:
                cands += [dict(r, layer=layer) for r in pool.get(layer, []) if r.get('file')]
            cands = list({r['id']: r for r in reversed(cands)}.values())[::-1]  # a recording two searches found, once
            if s.get('only'):
                cands = [r for i in s['only'] for r in cands if r['id'] == i]
            skip = [w.lower() for w in s.get('skip', [])]
            cands = [r for r in cands if not any(w in r['name'].lower() for w in skip)]
            for r in (cands if s.get('only') else cands[:MAX_PER_SOUND]):
                lic = LICENCE.get(r['license'], r['license'])
                if lic != 'CC0':  # fetch.py keeps CC0 only; checked again here
                    continue
                wav = os.path.join(tmp, f"{r['id']}.wav")
                full = to_wav(os.path.join(a.pool, r['file']), wav, CUT_S)
                clip = f"clips/{s['id']}.{r['id']}.mp3"
                to_mp3(wav, out, clip); n += 1
                src = {'title': r['name'], 'author': r['username'], 'licence': lic, 'page': r['url'],
                       'freesound_id': r['id'], 'length_s': full, 'downloads': r.get('num_downloads'),
                       'query': r.get('query'), 'layer': r['layer']}
                records.setdefault(s['id'], []).append(src)
                about = (r.get('description') or '').replace('\r', ' ').replace('\n', ' ').strip()
                versions.append({'key': str(r['id']), 'label': r['name'], 'game': False, 'clips': [clip],
                                 'about': (about[:220] + '…') if len(about) > 220 else about,
                                 'cut': full > CUT_S, 'm': numbers(wav), 'source': src})
            for tr in s.get('tries', []):  # an idea to hear: another layer's recording through a filter
                r = next(x for x in pool.get(tr['from_layer'], []) if x['id'] == tr['from_id'])
                wav = os.path.join(tmp, f"{s['id']}.{tr['key']}.wav")
                full = to_wav(os.path.join(a.pool, r['file']), wav, CUT_S)
                made = os.path.join(tmp, f"{s['id']}.{tr['key']}.made.wav")
                subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-af', tr['filter'], '-c:a', 'pcm_s16le', made], check=True)
                clip = f"clips/{s['id']}.{tr['key']}.mp3"
                to_mp3(made, out, clip); n += 1
                src = {'title': r['name'], 'author': r['username'], 'licence': LICENCE.get(r['license'], r['license']),
                       'page': r['url'], 'freesound_id': r['id'], 'length_s': full, 'downloads': r.get('num_downloads'),
                       'query': r.get('query'), 'layer': tr['from_layer'], 'made': tr['filter']}
                records.setdefault(s['id'], []).append(src)
                versions.append({'key': tr['key'], 'label': tr['label'], 'game': False, 'clips': [clip], 'about': tr['about'],
                                 'cut': full > CUT_S, 'm': numbers(made), 'source': src})
            sounds.append({k: s[k] for k in ('id', 'title', 'about')} | {'versions': versions})
        tabs.append({k: t[k] for k in ('id', 'title', 'about')} | {'sounds': sounds})
    json.dump({'cut_s': CUT_S, 'tabs': tabs}, open(os.path.join(out, 'effects_board.json'), 'w'), indent=1)
    json.dump({'_doc': "Every recording on the Sound effects board (#1381), by sound: its Freesound page, author and "
                       "licence (CC0 only). Written by build_effects.py; the audio itself is not in the repo.",
               'sounds': records}, open(os.path.join(HERE, 'candidates.json'), 'w'), indent=1)
    print(f"{sum(len(t['sounds']) for t in tabs)} sounds, {n} clips in {out}")


if __name__ == '__main__':
    main()
