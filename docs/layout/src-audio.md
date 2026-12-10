## src/audio

- `src/audio/synth_sounds.gd` — `SynthSounds`: every sound made in code, cached (22 kHz; the sound
  lab's at 44.1 kHz, `HI`). `src/audio/game_audio.gd` — `GameAudio.play(host, id, at, opts)`: a
  sound heard from where it happened (the sound lab, `docs/briefs/sound-lab.md`): started
  distance / 343 m/s late (a physics-time timer), the air's high shelf by distance, the `Room` bus
  under a roof walled every way (`RoomSmall` when the four rays make its floor under `small_room_m2`: a cell,
  an office; `GameAudio.room`, `bus_for`, C6), `Muffled` (`RoomMuffled`) with a wall between the ears (the current
  `AudioListener3D`, else the camera) and it, and outdoors `slaps()`: image sources off the nearest
  fronts. `GameAudio.gunshot` (the report, the roll, the slaps); `GameAudio.blast` (the blast, its roll, the
  slaps, debris landing round it after; `BlastEffects`). Breaking (`Structure`, `StructureMember`,
  `OilLamp`) goes through it too. At most `max_voices` placed sounds at once and `limit` of one
  (`_room_for`: the quietest at the ears gives way); a delayed one waits on a timer wired straight
  to its `play()`. A fire's loops (`FireSystem`: crackle, and a roar by size) are re-placed as it or
  the ears move (`replace_loop`); the player's steps knock on timber and crunch on dirt. `ImpactEffects` plays a pass
  (`crack` only faster than sound, else `whirr`; `zip` tumbling), a strike (`impact_<surface>`) and
  a glance (`glance_<surface>`) through it, one per charge. Dials in `config/sound.tres`
  (`SoundTuning`); the buses are made in code beside Master. `--old-sound` puts the gunshots back as
  before the lab (its "before" from one build). Measured by `experiments/sound_lab/`.
- `src/audio/room_murmur.gd` — `RoomMurmur` (#810, the first night's arrival): a room's murmur as a bed,
  owned by `SaloonRoom` (data `room.murmur`, valley_folk.json). The men talking (in, calm, not the band,
  not `quiet`) in up to three groups by where they are (k-means), one loop (SynthSounds' `walla`, a
  wordless stand-in) at each group's middle, `db` + 10 log10 men + the mood's; GameAudio re-places each
  every 0.25 s, so it builds down the street through the boards and is all round you inside; a hush takes
  it as the men turn. `heard_db` (GameAudio.heard_db summed) is what `tests/test_first_night_arrival.gd`
  measures along the walk; `read room` shows its groups. `GameAudio.walled` needs a wide thing between
  (the lines `SIDE_M` either side blocked too): a post or a stove pipe doesn't muffle a room.
- `src/audio/men_sounds.gd` — `MenSounds` (combat C6, #1375): what you hear of other men, ticked by
  `PeopleTick` after the people's tick (Prof `men_sounds`). Their steps each `STEP_M` of ground covered
  (boards or dirt by `surface()`, louder running); the hammer (drawn, after a shot with a round left, loaded
  again); `OutlawBrain`'s reload by its `_reload_left` (the gate, each case knocked out as real brass by
  `ImpactEffects.spent_case`, each round in, the gate shut); a body down (the ragdoll pelvis's fall stopped;
  prone, a softer drop); spent cases and dropped guns landing (groups `spent_cases`, `dropped_guns`, their
  first two bounces); glass underfoot (`glass_under`, a `glass_shards` node within `glass_foot_m`; your steps
  too). Dials in `SoundTuning` "Other men (C6)". Synthesised stand-ins (`case_*`, `body_fall_*`,
  `gun_drop_*`, `glass_crunch`). Tests `tests/test_men_sounds.gd`.
- `src/audio/blast_sounds.gd` — `BlastSounds` (#596): dynamite from recordings, sets of layers
  (crack, boom, sub, roll, debris_dirt/wood/glass, groan) in `assets/audio/blast/sets.json`;
  `SoundTuning.blast_set` picks one (0, or a set with no files: the synthesised blast), `-- --blast-set=N`
  overrides it. `GameAudio._blast_recorded` places each layer (the crack full only close, the sub
  furthest; boards, glass and a groan only with a building near). Recordings are Freesound CC0 only,
  fetched on Actions by `tools/sounds/fetch.py` (`.github/workflows/sounds.yml`, the repo secret
  `FREESOUND_API_KEY`; what it fetched goes to the branch `claude/gameplay-dynamite-sound-pool`, encrypted to
  `tools/sounds/pool_key.pub` by `tools/sounds/pool_key.sh`: Freesound's API terms allow
  intermediate copies only and no publishing of its content outside the game; deleted once the sets
  are chosen).
  Blind clips per set: `experiments/sound_lab/blast_clips.py` (5, 30, 150 m and the saloon).
  The set (Sean's pick of three, 2026-11-04): felixblume's mountain dynamite with boilingsand's
  M-150 as the crack, Freesound CC0 (#599), cut by `experiments/train_lab/recordings.py
  --manifest=experiments/sound_lab/blast_recordings.json` into `assets/audio/blast/s1/` (crack,
  boom, sub, roll; no debris, glass or groan yet). Your ears hold clear `BlastTuning.ear_hold_s`
  after a blast reaches you, then dull over `ear_ease_s` (the crack comes through first).
- `src/audio/band.gd` — `Band` (#799): the band from one tune's note data. `tools/band/render_band.py
  TUNE` renders each part once by the sound lab's own models (`experiments/sound_lab/fiddle/`: fiddle
  B, banjo, piano, harmonica, bones, tambourine; ~3 min, the banjo most of it) into
  `assets/audio/band/<tune>/<part>.ogg` (all from the tune's t = 0, levels baked) and `notes.json`
  (bars, phrases every 4 bars, the fiddle's strokes, the piano's keys). `config/band.json`: the lot,
  hours, tunes, players (a `man` plays it in person; without, placed sound only). Every part an
  AudioStreamPlayer3D on one clock, re-placed by `GameAudio.replace_loop` every 0.25 s (Room,
  Muffled, the air; no distance delay). A part stops any time (`stop_s`, the bow lifted), comes in
  only at a phrase's top; a shot within `shot_m` stops all and they start `quiet_s` after the last
  at the top of the phrase they stopped in; a killing within `death_m` ends their night; out of hours
  they finish the tune. The clock follows the parts (a slow frame); with no audio device (Dummy: tests, a movie) the parts
  follow the clock. Built by `ValleyFolk` when the band's lot is the set's (`-- --no-band`: not).
  `PlayChore` (src/people): a folk man with `plays` at his instrument (the pianist in his chair's
  SitChore), his hands by `reach_to` from `Band.bow_at` / `hand_at`; the fiddle and bow drawn from
  the prop lab's `fiddle.glb`, held. Bridge: `band [hush]`. Tests `tests/test_band.gd`.
  #938: `nights` by the town's day kind: Payday Night all six on saloon B's stage (`hall` saloon:
  its spec's use points or `local` points; the curtain drawn open), the stage's own upright
  (valley_folk.json `set.stage_piano`); other nights the fiddle and piano in the bar room's piano corner (#1230). Folk
  places, spots and props can be in a spec building (`hall` + `local`/`use`, `ValleyFolk.halls`
  = ValleyWorld.buildings; `stair_to` marks a stair link): `saloonb_*` up the outside stair, the
  upper hall, the wing and its steps. Two tunes (Payday Night, Turkey in the Straw), each with a
  hurried render (`render_band.py --faster=1.15` into `<tune>_fast/`): a `fight.kinds` deed near
  (shove, kick) and they go over to it at the next phrase's top, back `fight_s` after the last
  blow; a gun drawn or aimed near stops them. No numba here: `PYTHONPATH=tools/band/nonumba`.
