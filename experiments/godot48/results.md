# Godot 4.8 trial (#1761): the measurements

4.7.2 (main `02b9769d`) against 4.8 stable, the same machine (4 cores, no GPU), 2026-12-22. The tests' outcomes go on the issue.

## Headless, `perf_bench.gd` (ms, best of three runs each, the engines in turn; 4.7.2 → 4.8)

Two engines can't share a process, so these are separate processes run alternately. The runs' ranges overlap in most scenes:
a few percent either way is noise.

| Scene | total | people | physics | structures | else | engine | avg | p99 |
|---|---|---|---|---|---|---|---|---|
| blast | 10.51 → 9.64 | 3.31 → 2.95 | 0.53 → 0.51 | 0.77 → 0.71 | 5.07 → 4.80 | 0.46 → 0.53 | 16.17 → 14.83 | 23.51 → 22.92 |
| brawl | 11.10 → 9.68 | 4.72 → 4.06 | 0.53 → 0.55 | 0.67 → 0.58 | 4.44 → 3.65 | 0.76 → 0.68 | 17.07 → 14.90 | 26.89 → 23.96 |
| day | 8.78 → 7.56 | 2.81 → 2.46 | 0.47 → 0.47 | 0.59 → 0.50 | 4.16 → 3.50 | 0.57 → 0.43 | 13.51 → 11.62 | 18.92 → 16.60 |
| gunfight | 14.40 → 13.66 | 6.34 → 6.53 | 0.53 → 0.61 | 1.10 → 0.91 | 5.36 → 4.82 | 0.51 → 0.70 | 22.16 → 21.01 | 41.71 → 40.41 |
| night | 11.68 → 10.61 | 4.48 → 4.11 | 0.58 → 0.52 | 0.62 → 0.55 | 5.21 → 4.72 | 0.57 → 0.60 | 17.97 → 16.33 | 24.37 → 21.40 |
| road | 7.76 → 7.68 | 2.22 → 2.10 | 0.48 → 0.48 | 0.59 → 0.56 | 3.64 → 4.04 | 0.55 → 0.49 | 11.94 → 11.82 | 16.58 → 15.85 |
| rr_crowd | 15.84 → 14.00 | 6.97 → 6.44 | 1.03 → 0.89 | 0.66 → 0.57 | 5.71 → 4.92 | 1.02 → 1.18 | 24.37 → 21.53 | 38.71 → 30.11 |
| saloon12 | 12.63 → 11.31 | 5.24 → 4.71 | 0.70 → 0.61 | 0.65 → 0.55 | 5.02 → 4.44 | 0.99 → 0.94 | 19.43 → 17.40 | 26.59 → 23.07 |

`chaos` (one long scene, its mean): 35.7 → 30.8 (runs 37.4, 35.7, 35.8 and 30.8, 37.1, 34.2).

## The valley's memory

| | 4.7.2 | 4.8 | 4.8, textures streamed |
|---|---|---|---|
| Loading, headless: peak resident, MB | 4,136 | 3,940 | 3,616 |
| Loading: Godot's own (static), MB | 3,607 | 3,506 | 3,181 |
| Textures drawn, the street at saloon B, MB | 1,284 | 1,284 | 1,144 |
| Textures drawn, the undertaker's, MB | not taken | 1,555 | 1,296 |

Streaming on: 430 textures converted (356 MB of source); 962 that aren't GPU-compressed and 26 without mipmaps can't be, and
the many composed in code aren't. Its boots and bar views weren't measured: the software renderer ran out of memory there.

## Render CPU on the software renderer (ms, least of 12 frames; 4.7.2 → 4.8)

street 3.83/3.44 → 3.54/3.46; boots 1.30 → 1.28; bar by day 1.66 → 1.79; bar at night 1.60 → 1.76 (the bar's 4.8 figure is
from a longer run than 4.7.2's: not quite like for like).

## The looks, 4.8 on a real GPU (RTX 2000 Ada, medians of 120 frames)

| | off, GPU ms | contact shadows | multi-bounce AO |
|---|---|---|---|
| street | 13.12 | +0.26 | +0.03 |
| boots on the boardwalk | 6.21 | +0.32 | +0.01 |
| bar by day | 9.98 | +0.33 | +0.02 |
| bar at night | 11.05 | +0.31 | +0.02 |
| undertaker's showroom | 9.20 | +0.30 | +0.01 |
| undertaker's trestles | 16.36 | +0.19 | +0.01 |

No render CPU cost seen from either. Contact shadows are cast by the sun and moon only: a hairline at a boot's edge in the sun,
nothing under the trestles or on the bar. Multi-bounce AO lifts the dark corners by under 1 in 255. GPU jobs: $0.16 in all (one
found no card, one stopped on a slow upload, one done).

Stills: `stills/gpu_*.jpg` (off, contact shadows, multi-bounce, both), `stills/stream_*.jpg` (streaming off, on).
