## src/people: Speech: the one gate and the one director (#2056; `src/people/speech.gd`, `speech_watch.gd`, `config/speech.json`)

**Every line anyone says goes through `Speech.say(speaker, text, opts)`**; nothing else emits `Events.spoke` or
`Events.overheard` (`tests/test_speech.gd` reads `src/` for it). `opts`: `tier`, `key` (the line's id), `needs`
(the line's own, from its data), `to`, `heard` (Overheard's info: it goes out as `overheard`), `born` and `keep_s`,
`pin` (a story's line, kept on screen over barks). The wrappers pass them on: `Act.speak` (scene, pinned, key
`moment.<act>.<beat>`, the moment's `needs.<beat>`, an optional `to`: the man the beat is at), `OutlawBrain.say` (`outlaw.<kind>`, its wordings `config/outlaw_lines.json`, an optional `to`), `CivilianBrain.say`
(`civ.<kind>`) and `say_line(text, opts)`, `CompanionBrain` (`joe.<kind>`), `HostageBrain`, `CardGame._say`
(`card.<kind>`), `ValleyFolk.say_soon(man, text, opts)` (said on the physics frame, `born` stamped), the folk's
`_later` rows (`[when, man, text, to or null, chat_m, opts]`), `Overheard.flush`, `TownDirection`, `DayOne`, `Notebook`.
- **The gate.** Under every line: the speaker in the world, alive, awake, able to speak. Over that, the line's
  `needs`, checked when it's said: in `config/speech.json` by key (the exact key, else the longest entry ending in
  `.` or `_` the key begins with), in a town script line's own `needs` (`TownScript.says_needs`), in a moment's
  `needs.<beat>`. The needs: `armed`, `gun_out`, `loaded`, `wounded`, `hit_by_own`; `to` and `player` (`alive`, `awake`, `within`
  m, `gun_out`, `empty`); `scene`, `in_scene`; `fact` (the story's: a value, or a list of values, `""` for not set); `happening` (TownHappenings answers) and `quiet` (seconds since the
  town heard a shot, ValleyFolk answers), through `Speech.source(name, callable)`; `heard` (#2248: Harlan stood and heard this line, whole
  and on the screen: its key, a beginning ending `.` or `_`, `{key, by, today}`, or a list of them all; Overheard answers, for
  talk under its `KEPT` beginnings); `awake: false` (a groan),
  `voice: false` (a grunt); `knows` (#2078: a fact or a list he must know, `{n}` the key's n-th part: `dead.<id>`,
  `down.<id>`, `killer.<id>`, `news.<rid>`, `theft`, `theft.who`, `harlan[.<what>|.shot]`, `scene.<moment>`; told outright by
  `Speech.tell` (an Act tells its cast `scene_knows()`: `scene.<moment>`, its data's `knows`, a death within 40 m of its
  claimed men), else ValleyFolk's source, `TownNews.knows` (his own version; a death by #2082's `BodyStages.knows`); no
  news, he knows; on so far: `dead.` (the mentions), `news.<rid>` (the gossip and the telling), the theft's cries and
  tells, `harlan.killer.`, the burial's every line; SpeechWatch's `unknowing`). An unknown need is false. A line not said is in `Speech.refused` (who, key, text, why:
  `dead`, `out`, `absent`, `no_voice`, `late`, `cast`, `busy`, `needs:<which>`) and counted in `Speech.counts`.
- **The director.** `Speech.Tier`: SCENE > VIOLENCE > PLAYER (your word's answers, the bar, the law's verbs,
  manners) > HAPPENING > AMBIENT. One thing at a time (`speaking(man)`, a line's length by `pace`): a line no
  higher than the one he's saying isn't said (a scene's, a reaction's and an answer to you cut their own kind; a cry of pain or fright, the keys in `cuts`, cuts anything; a system's next line (the same
  key family, `card.`, at the same tier) cuts its own last: its gaps are its own). A scene's man
  (`in_scene`: a SceneHold's cast, `Speech.claim(men)` till `release`, or `scene_keeps_s` after a scene's line of
  his) says no happening's or ambient line, but the keys in `cast_keeps` (his table's talk). A line waiting past
  `keep_s` (by tier, from `born`) is dropped. `tiers` in the data gives a key another tier than its system's (the
  townsfolk's reactions to your deeds are answers to you); `Speech.settle()` ends every line (a clock jump).
- **The watch** (`SpeechWatch.new()` ... `stop()`): listens to both signals and judges each line itself: `round`
  (not from Speech), `dead`, `out`, `absent` (these four are `faults()`: a test's or the soak's failure), `stacked`,
  `repeat_man`, `repeat_any`, keys said `too_often()`, the catalogue's keys `never_said()`, and what Speech stopped
  (`stopped()`). `Speech.on = false` (the soak's `--speech=off`) says everything as before #2056 and counts what
  would have been stopped: main's lines.
- Needs in so far (#2070, #2075): the town's happenings and reactions, the overheard exchanges, the chat replies, the
  manners answers, the room's answers and the round's thanks (said a beat later, at a man nothing checks again); the
  moments' beats at a man (#2080: Joe's "Look at me" to Kett, "He's gone, ma'am", Cody's word over Earl) and Kett's
  "they're dead, ain't they" (`crew_dead`, the cabin's source: the hideout's crew now, else `nojustice.crew`; with any
  left `line_beat` gives `not_only_alive`, so the knife never waits on a refused line). The brains' lists are data (#2089:
  `config/outlaw_lines.json`, `civilian_lines.json` with FetchHelp's runner, `farm_lines.json`: the hostage, HouseDefence's
  calls, the farmhouse's own and its men's idle talk); a wording there may be `{text, needs}` (read lazily from
  `speech.json`'s `wordings`: the lists load inside Speech's own loading), and `Speech.true_wordings` leaves out the ones whose
  needs don't hold ("He's empty!": `to: {empty}`); "Watch where you're shooting!" needs `hit_by_own` (a friend's round
  in him, the brain's `hit_by_own_at`), a near miss says `watch_it_near`; "Put that thing away" your gun out, "Nobody's hurt" `knows_down: false`, Brody's "Quit your
  fidgeting, old man" the old man awake. The data files' lines (#2089, 5b): Joe's `your_shot`, `down_leg`, `leg_again` and `cant_stand` need a wound, "Not at me" your gun out
  (`player: {gun_out}`), "You are hit" a wound on you (`player: {wounded}`); the card table's
  drifter's "You're a lucky old man, Earl." (`by.drifter.lose`, read through `wordings` too) `to: {person: earl}`, the
  winner (`CardGame._say(..., to)`); `body.undertaker.*` you there (within 10 m: the "stay" word is said 2.6 s after the
  first). Day one's and TownDirection's lines are said where their callers have just checked you (`within`), so none. The loose ends (#2089, batch 6): an `Act` takes its cast's voices with `claim_cast(men)` and lets them go at
  `_finish`, `release_cast()` or when it leaves the tree (the funeral's mourners from the gather to the walk back; the
  hideout's crew); Harlan's own words (G's shouts, the quick word) are asked of the director with
  `PlayerWounds.own_say(text, s, "player.shout.<what>")` (tier PLAYER, `silent`: counted and his voice kept, nothing
  emitted, shown only if said; the quick word counts as `player.word.<line>`); a talk line waiting for room on the
  subtitles' list (`_waiting`) is dropped unshown once the director's `keep_s` for its tier (`Speech.passing_keep_s`)
  has run out, as well as its own reading time. **What's printed** (#2230, `PlayerWounds._reads`; `Speech.passing_tier`,
  `passing_key`, `passing_to` while a line's in the air): a scene's always; else talk within `TALK_M`, a shout (VIOLENCE)
  `SHOUT_M`, each `WALL_SHARE` of it through a wall; talk that isn't yours (not said to you, nor at your elbow) only with
  fewer than `TALK_ROWS` rows up, and it never waits; an overheard talk stays its `floor_s` before another takes its place. Tests: `tests/test_speech_ends.gd`.
