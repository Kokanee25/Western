# The social lab (#1423)

Sean, 2026-12-01: "a social simulator side program... not tied to the in-game... just running and go
through all the thousands of scenarios... to make sure they're all working and they all make sense and
they're all lining up." A lab (labs measure; parts live in the game): the town's minds run with no
scene, no bodies, no rendering and no physics, for thousands of seeded days, every rule checked each
step, and what happened written in words.

```sh
python3 experiments/social_lab/run.py --days=1000 --seeds=1-20          # ~3.5 min a seed; 20 seeds ~8 min on 4 cores
python3 experiments/social_lab/run.py --days=1000 --seeds=1-20 --proposed   # with the people who have a card and no body yet (#1434)
python3 experiments/social_lab/run.py --report-only --out=build/social_lab  # the reports again from the JSON
python3 experiments/social_lab/run.py --save-check=3:40 --seeds=1-3     # saved day 3 at 15:00, loaded: the same after?
godot --headless -s res://experiments/social_lab/lab_main.gd -- --seed=1 --days=30 --out=build/x   # one seed
```

Writes in `build/social_lab/` (`--out`): `summary.md` (rule failures and oddities first; Harlan's verbs
and their answers; incidents; the missions table; day kinds; encounters and the pairs who never meet;
seating; line coverage; script errors), `chronicle.md` (the first seed's first week, a day at a time),
`people.md` (each person's full days that week: where, when, with whom, every line said and heard),
`demand.md` / `demand.json` (the line demand list), and `seed_N.json` per seed.

## What runs, and what stands in

**The game's own code, unchanged:** ValleyFolk (out of the tree: its data, clock, book and state) and
its FolkDayBook (the hour, the town's day, day kinds, each man's block and round legs `_leg_step`, the
news' turn `_news_turn`, talk sets `line_for`, `bark_ctx`, `bark_for`), FolkRoster's spots and
`point_of_lot`, ValleyLayout, TownBook, TownNews (records from `Events.noise`/`deed`/`person_died`,
versions from `heard`/`saw_down`/`found`/`_rough`/`table`/`bar`/`night`, telling `_piece`/`_told`, the
book's telling `_book_step`, `overnight`, `view_of_harlan`, `line_of`, `to_say`), TownRegard
(`saw_harlan`, `opinions`, `band`), TownBarks (`pick`, `holds`, `specificity`), TownScript, Overheard
(`tags_of`, `heard_day`), TownDrunk (`jibe`, `answer`, `_let_go`, `_in_jail`, `round_bought`), TownLaw (#1433: an arrest's news, regard and lines),
StoryState and Missions (`ready`, `acts`). The save check uses ValleyFolk.save_dict and the game's own
FolkSave.load_minds (#1430).

**Tokens** (`lab_tokens.gd`): the game's HumanBody, CivilianBrain, Senses and Player with only what
builds or ticks a body overridden (no mesh, skeleton, physics, PeopleTick; `face` does nothing). A
token man has his id, seed, dials and a Physiology (alive, conscious); his Senses' `sees` asks the
stand-in world.

**The stand-in world** (`lab_town.gd`): where each man is (his block's place: a lot's ground or walk, a
building's room `hall:`, a building on the book `in:`, a way out of town `away:`; a point by ValleyLayout),
who sees whom (the same place, or both out of doors within 60 m by day, 14 m by night: the people
layout's reaches), who hears a shot (300 m awake, 60 m asleep), who's near enough to talk (the same
place). A step is a quarter hour (28 s of the game's real time; TownNews's frame ages are shifted to
match, as its own `load_dict` shifts them).

**The lab's own pieces, where the game's need a body** (said so, not copied): pairing two calm men in
one place for telling (TownNews.step pairs bodies within 3 m), choosing an exchange to hear
(Overheard.fitting needs bodies stood at posts and the player: the lab asks the same rules, each
exchange's cast free at spots of its place by `tags_of`, the opener's `if` by `TownBarks.holds`, not
heard today by `heard_day`, in fitting's order), who hears a line (everyone awake in the speaker's place: TownBarks' `hearers_of`; the game's is 12 m), the speaker when Harlan comes by (ValleyFolk._talk_step's
order: his news, his set's line, a `pass` bark), the card table's deeds (ValleyFolk._on_table_deed's two
calls; its pot's place is the room's), and the undertaker coming on a man nobody saw die
(`_dead_step` walks a body: the lab makes its `news.found` call at six the next morning).

## The proposed people (`--proposed`, #1434)

The roster has bodies for 19 day folk; docs/story/people.json has cards for 60. With `--proposed` every card
with `day_blocks` and no day in config/valley_folk.json joins the run, from the card: its blocks (the roster's
own format, the town's own spots), `dials`, `home_in`; women take the `townswoman` pool. They go into the run's
copy of the roster only: the file is the people factory's (#1415). Places their days name that aren't lots yet
(the depot, the Silver Spike, the church, the section house, the mine, the Baron's house) are people.json's
`proposed_places`: a room they meet in, and one Harlan walks to if `public`. Caleb Rudd (`runner`) stays the
story's act man and has no day. Nothing changes without the flag.

**Ties** are data now (people.json `ties`): `tie(a, b)` gives a's tie to b (family, friend, enemy, owes, owed,
works_for, employs), a like or dislike only where there's no tie. The demand list has a row for every tied pair
who are together where Harlan can hear and have no exchange written (kind `pair`).

## The scenario generators (`lab_scenarios.gd`, seeded)

- **Harlan** walks an hour at a time (away a fifth of the time, the saloon most evenings) and does none
  to three verbs a day at any hour, to whoever's there: shove, kick, shoot to wound or kill, fire in the
  air, draw, aim, get drunk at the bar, buy a round, win a pot, have a bluff called, call a cheat (true or
  false), No Law's night verbs, nod or shake at Sarge's jibe, stand Sarge a drink, walk him to the jail,
  let him go, arrest a man (answered by TownLaw since #1433), take a man to the jail and let a kept man go
  (#1433 merge 2: TownLaw.jailed, let_go, Harlan at `lot:jail` for the let go), and the manners list's (#1274,
  TownManners.broke: Earl's chair, the empty chair, a chair knocked over, mud, a man's bar spot, a stare, broken
  furniture, Earl carried: a kindness, remembered; a kindness owed already moves regard only, and a barkeep warm to the
  top moves no more, so `carried_earl` reads low). Verbs the game hasn't got
  are listed as missing, not invented: help, cheat at the cards, ignore a crime, look the other way,
  detain, the drunk tank.
- **The missions**: each dawn every act the table has ready (Missions.ready) starts at its hours, its
  `sets` given values the game's own conditions test for (missions.json, valley_folk.json, the town's
  script, the moments). No Law's night has Cody shoot Earl at the cards (a story record).
- **Incidents**, about one day in ten: a man shot or killed by a rider, a man dying of nothing anyone
  did, a fight between two townsmen, a theft, an arrest, a fire, the train. Payday and Sunday come from
  the calendar.

## The rules (`lab_checks.gd`, each failure with its seed, day and hour)

`sensed_unseen` (a version saw/heard by a man the world had unable to), `news_early` (told by a man who
doesn't hold it), `told_apart` (told across places, not overnight), `dead_learn` / `dead_talk` /
`dead_walk`, `asleep_talk`, `heard_twice` (a man, Harlan included, hears the same words twice in a
town day), `regard_bounds`, `regard_wrong_way` (a deed's regard against its dial, his view of Harlan
unchanged), `two_places` (on the book and at a spot), `day_kind` (Sunday and payday by the calendar,
uneasy after a killing or shooting the town knew of, and only then), `act_early`, `verb_unanswered`,
`slot_unfilled`, `slot_blank` (a slot filled with nothing: two spaces), `empty_line`. And the save check: carried on vs. saved and loaded mid-day, the first
difference in lines said, versions held or places (`game_save: same` since #1430, seeds 1-6 at 2:60, 3:40, 7:70).
The lab never steps TownManners' acts, so an act it starts (a crowd at the bar) holds its man for days: at 5:20
seed 1 differs by that (the act isn't saved, by design), not by the save.

`tests/test_social_lab.gd` runs two seeds for four days: no script error, and no failure but the known
findings (its `KNOWN`, each an issue).

## A long run is an emptying town (#1434)

Incidents kill and nobody replaces the dead: by day 1000 the 19 of the roster are all dead, and
so are the 50 with `--proposed`. Rules, coverage and saves want the long run; **anything per week (the demand list,
hours together) wants the living town: `--days=28 --seeds=1-100`**. demand.md says how many were dead at the end.

## What the lab can't say yet

- **Leads** in what's overheard: the script marks none (no exchange says where a man is or what's
  planned in a way the game can check), so "a lead is true when heard and leads somewhere" has nothing
  to run on: a finding.
- **A townsman's funeral**: only the sheriff's exists (an act); `if_dies` lines in people.json aren't
  wired to anything, so "the dead don't attend their own funeral" and "the eulogy fires for the right
  people" are findings, not checks.
- **A day for the proposed people's Sundays and paydays** is only as good as the card's blocks: most have one
  ordinary day.
- **Seating**: who sits with whom is each man's day (his block's card chair), not a seating system.
- **Harlan's own state**: the stand-in has no drink, wounds, gun or carry, so Sarge's jibes keyed to what he
  sees on Harlan (`you`: drunk, glass, hurt, bloody, carrying...) never come up here; they count as never said.
- **What a body does** (Reaction's flight and gawking, chores, the card game's hands, the bar's pour, the
  band) isn't run: only the words those call for (`react.gun`, `react.shot_far`, `react.shove` by
  ValleyFolk.bark_for, as Reaction's stages and CivilianBrain._saw_shove call it).

## Findings, 2026-12-01 (20 seeds x 1000 days, main at 22900118)

Rule failures and oddities, each an issue: #1426 the same words heard twice in a town day (slice); #1427 no
card game after No Law's night (slice); #1428 the news and regard (a blank name in told news, a natural death
as a killing, small news retold daily, men indoors deaf to shots, Sarge heard through walls, fear falling when
Harlan's shot hits); #1429 the law's verbs (an arrest unanswered, Sarge's answers run dry, verbs not in the
game); #1430 what a load changes (the save check). The sample week and the line demand list went to Sean on
#1431. The story's acts all play in 19-20 of 20 seeds; no act early, nobody in two places, the dead never
talk, walk or learn, no day kind against the facts, no unfilled slot.
