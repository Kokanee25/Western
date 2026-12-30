# The face lab (#2140)

The private cast's MetaHuman, drawn as the game draws him, held still, at fixed framings and in fixed
light: so a change to his face (a material dial, a light) is judged close and at a distance on **the
same frame** before and after. Sean, 2026-12-21.

```sh
python3 tools/characters/face_lab/face_lab.py run --small                  # lavapipe, ~2 min: iterate
python3 tools/characters/face_lab/face_lab.py run --small --runs="before:;after:mh_eye.cornea_coat=1.0"
python3 tools/characters/face_lab/face_lab.py gpu --name=face-lab-<issue> [--post=<issue>] --runs="before:;after:..."
python3 tools/characters/face_lab/face_lab.py sheet DIR                    # the sheet again from a run's frames
```

Each makes `sheet_hat_on.jpg` and `sheet_hat_off.jpg` (a row a light, a column a framing; with two
runs each tile is the first left, the second right) and, with two runs, `diff.txt` (each pair's mean and
largest difference, 0-255). `index.json` lists every shot with the light as drawn (exposure, sun, each
lamp's energy). The GPU run's frames land in `requests/render/out/<name>/` (JPEGs 960 wide).

Needs the cast laid in (`tools/characters/fetch_private.sh --cast`; never committed) and, for `run`,
lavapipe (`mesa-vulkan-drivers`; the script writes the git-ignored `override.cfg` that keeps lavapipe on
4 cores from deadlocking on the first frame).

## What it draws

Nothing is re-implemented: the game's pieces, put on a small stage of the lab's own.

- **Him**: a `HumanBody` cast as the game casts every man (`config/private_cast.json`: T1 at its `near`
  level), dressed by a look with his hat (`plain`) or without (`undyed shirt, no hat`); the game's MH skin,
  eye and groom materials and their dials (`HumanBody.mh_*`).
- **The look**: the game's `RealLook` (FSR2 at native scale, its environment dials) and `LightLooks` (its
  exposure and hung-lamp energy by the sun), on a viewport laid out as `main.gd` lays the game's.
- **The sky and clock**: `scenes/valley.tscn`'s own environment, sun, moon and `DayCycle` (the valley itself
  not built), with `RealSky`.
- **The lamps**: `OilLamp`s at saloon B's numbers (`config/buildings/saloon_b.json` `light.lamps`: falloff,
  reach, energy), the overhead one hung (RealLook shades it); the bounce placed by `RoomLight`'s rule (its
  tuning, `omni_window`, the floor's albedo).
- **The stage**: a plank floor, plain dark walls and a bar in front of him for the night; open ground for
  the sun. Lavapipe can't afford the valley; films for Sean are still shot in the valley.

Held still, so two runs are the same frame: his processing off once he's stood (no mind, idle, sway or
blink; eyes open), the clock held, the clouds held, each lamp's flicker held at its mean, each shot after
the same frames at the same step of FSR2's jitter. Two runs with no dials: `diff.txt` reads 0 at noon and
under 0.05 mean under the lamp on lavapipe.

**The light his face gets back** (#2127 step 3) is the game's own `FaceLight`, stepped by the lab for each framing
(`index.json` says how strong and from where); the stages are solid so its lines find the bar, the floor and the
ground, and the doorway counts as a window. The exposure and lamp shading stay as they were when Sean judged the
keys (a roof would open the game's eye by day: `real.exposure_indoor`, `ssao_light_indoor` held off).

## Framings and lights

| Framing | Camera |
| --- | --- |
| `eye` | 0.5 m from his eyes, fov 12, level with them |
| `face` | 0.85 m, fov 30, level with his eyes |
| `talk` | 1.2 m (conversation), the game's fov (`Settings.fov`), the player's eye height |
| `3m`, `6m` | the same at 3 and 6 m |

| Light | Hour | Sources |
| --- | --- | --- |
| `overhead` | 21:30 | saloon B's hung lamp a metre over his head: not by default; under a hat it lights only what faces up past the brim (nose tip, cheekbones' tops), as it would |
| `bar_lamp` | 21:30 | and a lamp standing on the bar, under a metre to his right (#2138) |
| `talk_fill` | 21:30 | and a reflector lamp on the wall behind you (#2138's fill; not by default: too weak to lift a brim's shadow) |
| `back_lamp` | 21:30 | the bar's lamp and a reflector lamp on the wall behind him: what a rim comes from (#2127 step 3) |
| `bounce` | 21:30 | and the floor's bounce, as RoomLight places one |
| `door` | 18:00 | **the judging key**: late-day light through a doorway in his left wall, 45° off his front, at his eye height (under the brim); the street bright beyond it; the lamps out (#2127) |
| `noon` | 12:00 | the sun and sky, turned 20° off his front |
| `afternoon` | 15:30 | the same, 35° off |

In the room (#2127, Sean: the night sky's blue had lit his shadowed face violet): its fill is an interior
probe as a building's (FalseFrontBuilding's, in DayCycle's group: saloon B's fill colour, 0.07 by night,
0.32 by day), so the sky's ambient never reaches in; the walls are solid, the doorway the only opening. A
**catchlight** at the light's low source (the door, the bar's lamp, the reflector) lights only his eyes
(`Layers.VIS_EYES`, on a MetaHuman's eye meshes alone): at 200x its energy his skin doesn't change. It is the game's own
(`EyeCatch`, #2127 step 2; outdoors at the sky in front of him).

`--lights=`, `--framings=`, `--hats=on,off`, `--turn=DEG` (his turn from the camera), `--size=WxH`;
`--settle=0.12` (`run`, iterating only: that share of the settling frames, in `index.json`); `--cast=claude/studio-X`
(`gpu`: the Studio branch the pod lays him in from, for a build not yet on its main).

## Dials (`--runs="NAME:dial=v,dial=v;NAME2:..."`)

Each run builds him afresh with its dials, and puts them back after: `mh_eye.<k>` (`mh_eye.wet=0`: his eyes
before step 2), `face=0` (no fill or rim), `face.<k>` (its numbers, `config/face_life.tres`: `face.fill_gain`), `shape.<name>` (a face shape held: `blink_l`, `look_left`), `mh_skin.<k>`,
`mh_groom_density|soften|edge.<shape>` (HumanBody's), `mh_hair.<k>` (`mh_hair.light=0`: Godot's one
highlight, his hair before step 5), `scalp=0` (his scalp left off: the hole of #2133), `mh=0` (the Studio's materials off),
`look.<address>` (any LookPreset address), `source.<name>` (a source's energy x: `overhead`, `bar_lamp`,
`fill`, `bounce`, `sun`, `door`, `room` the room's fill, `catch` the catchlight), `sss.quality|scale|depth_scale`
(Godot's screen-space subsurface pass).

## Traps

- **Judge on the GPU.** Lavapipe is for iterating. Under lavapipe one of the MetaHuman's materials gives a
  non-finite light that the glow spreads into a white blob over his face (not his skin's scattering,
  specular or pores, the eye's coat, the brows or lashes: #2140's probes); `--small` turns the glow off
  for it (`--no-glow`, recorded in `index.json`). The GPU shows none and keeps the game's glow.
- **More than two runs in one go: compare only the first two** (#2127 step 5, lavapipe). From the third on, every
  other run draws his hair without its own shadow from the lamps (lit pale on the lamp's side), the same dials or
  not and whatever `--settle`. Not found why; put `again:` (the first run's dials) last to see whether it did.
- A GPU run costs about $0.03-0.10 (config/gpu_budget.json's month cap); one pod a request.
- What it shows of known faults: the painted patches at his hairline and temples, the chin
  holes and hard cut under the brim (#2139, all in his head's texture). Light work is #2138's; this lab only shows it.
- `art_lab.gd` is the older portrait stage (the painted look, its own lights, no FSR2): for a MetaHuman
  under the real look, use this.
