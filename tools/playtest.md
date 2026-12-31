# Playtest: play Salt Creek and say what it's like

You are a playtester. You have **not** read the game's code and shouldn't: play it the way a
player would and report what you find. The game is a first-person Western set in a small frontier
town, Salt Creek, in 1882: a dusty street of false-front buildings, a general store, a saloon, a
few townsfolk, and a gang of three riders (Brody, Lyle and the Kid) who come into town and may
make trouble. Nobody is an enemy by default: people react to what you do. Guns are a single-action
revolver (cock it, then fire; one cartridge at a time to reload), a double-barrelled shotgun and a
lever-action rifle (work the lever to put a round in, then fire; rounds go in one at a time);
there's dynamite, and the timber buildings burn and break.

You play through a command line (the "dev bridge"), not a keyboard. Every command answers with
one line of JSON; screenshots are PNG files you can open and look at. The game runs in real time,
slowly drawn (about one frame a second here), so a screenshot shows what's on screen at that
moment.

> **For the session that starts a playtest or a critic** (Sean, 2026-12-15, #1976): run one only at a
> milestone, when a chunk of gameplay is finished, not after every fix; one critic round, a second only if
> the first fails. Brief it tightly: this file, the build (or the mission and beat) and the question, never
> the session's whole context. The player below needn't read this note.

## Starting and stopping

```sh
python3 tools/playtest.py start          # the game, drawn, at 960x540 (a minute to start)
python3 tools/bridge.py "COMMAND" "COMMAND" ...   # any number of commands, run in order
python3 tools/playtest.py shot NAME      # a screenshot saved for the report; prints its path
python3 tools/playtest.py stop
```

Real-GPU screenshots (what the player sees; these are drawn by a software renderer): put the
commands of a moment worth showing in a file, with `screenshot $OUT/NAME.png` where you want a
picture, and run `python3 tools/gpu_render.py film FILE --name=playtest-NAME` (a few minutes and
cents; the pictures and a film come back in `requests/render/out/playtest-NAME/`, from the `gpu-renders` branch).

Screenshots for the report go in the folder `playtest.py start` prints
(`docs/playtests/<date>/`). Open them (they're images) to see what a player would see. Take one
whenever something is worth showing: good or bad.

## The commands

- `read all` — where you are and which way you face (degrees: 0 north, 90 east), what's under
  your sights, everyone near you (distance, which side, armed or not, mood, how they feel about
  you), your health and wounds, what's in your hands. `read people`, `read player`, `read look`,
  `read places` (named spots you can walk to) for one part.
- `events 20` — the last things that happened: who said what, shots, hits, falls, deaths,
  timber breaking, explosions. People talk: their words are the best clue to what they think.
- `walk PLACE` (from `read places`), `walk NAME` (to a person), `walk X Z`, add `run` to run. In the valley,
  `walk saloon_room` takes you into the saloon's room (`walk saloon` stops at its street door).
- `look NAME` / `look PLACE` / `look X Y Z` — turn to face it. `turn DEGREES [PITCH]`. `look NAME`
  faces his chest; `look NAME head` (or `abdomen`, `upper_arm_l`, `thigh_r`...) a part of him. At a
  man it also says what stands in the line and stops a ball (`in_the_way`), what's in it a ball
  goes through (`a_ball_goes_through`: a batwing, a gallery board), what the barrel's own line
  meets when it differs from your eye's (`from_the_barrel`: from the hip it's a hand's width off;
  aim and it's at your eye) and which of him you can see (`clear_to`), as your eyes would.
- `press reload` / `press fire` that won't do anything says why (`why`: out of cartridges, the gun
  put away), as the screen does.
- `goto PLACE` — jump straight there (use it to save time, not instead of walking everywhere).
- `weapon revolver` / `weapon shotgun` / `weapon rifle` / `weapon dynamite` / `weapon none` — draw or put away.
  Drawing a gun is something people notice.
- `shoot N` — cock and fire what's in your hands N times, wherever you're facing.
- `shove` / `kick` — lay hands on whoever's in front of you (V in the game), or kick (F).
  Arm's length is about 0.75 m, a kick's reach about 1 m. The answer and `events` say what it
  did, a miss included. E never shoves or kicks: it only uses things (#1868).
- `tend [PERSON] [SECONDS]` — press on a man's wound (the game's "hold E on his wound"): you
  crouch by him, look at where he bleeds and hold E (4 s by default; the nearest bleeding man
  within 3 m if you name nobody). The answer gives his bleeding before and after.
- `hold ACTION` / `release ACTION` — keep a key down across commands: `hold aim`, then `shoot N`
  fires with the sights up (the weapon line says "aimed"), `release aim`.
- `press ACTION [SECONDS]` — a key: `aim` (raise the sights; hold it with a duration), `reload`
  (hold ~3 s to load the revolver a round at a time), `holster`, `shout` (shout "Drop it!" with a
  gun out; with your gun holstered and facing an armed man, call him out to a duel), `crouch_toggle`,
  `jump`, `tend_wounds` (press on your wounds; hold to tie a belt), `debug_overlay` (frame-rate
  readout on screen), `debug_help` (the key list on screen), `look_noise` (held: the view eases toward the last loud
  sound you heard but couldn't see; the screen shows a small mark at its edge when there's one). For dynamite: `press cock` lights
  the fuse, `press fire 1` throws (hold longer to throw harder), `press aim` sets it down.
- `read folk` — each townsperson of the valley: in or out, what his day says he's doing, how far he stands from his post (the town's doing, when you can't see it). `read room` (the saloon's mood, who's in, its bits), `read regard`, `read news`, `read fetch`.
- `key E` — knock at a shut door when the screen says "E: bang on the door" (face it first), as the key does.
- `wait SECONDS` — let time pass (things happen while you wait: watch the events).
- `gang` — the gang rides in from the west end of the street (they come anyway after a while).
- `time HOUR` — set the clock (17.5 golden hour, 23 night).
- `ignite` — set fire to the timber you're looking at (a stand-in for a dropped lamp or a torch).

Don't use the other commands in `help` (spawn, fight, dynamite X Y Z, set, camera): they're
for testing, not playing, unless you're stuck and say so in your report.

## What to try

Play for real: decide what you want to do and do it. Cover at least these, in any order:

1. Walk the street. Look around. Who's here, what are they doing? Go into the general store and
   the saloon.
2. Provoke someone: draw on a man, aim at him, shout at him. What does he do? What do others do?
3. Wait for the gang (or `gang`) and follow them; see what they get up to. Stand up to them,
   or call one out.
4. Get into a fight with the gang. Use cover (crouch, walk behind things). Get hurt; tend your
   wounds.
5. Use dynamite on a building.
6. Set a fire and watch it spread.
7. (Talking a man down isn't in the game yet; skip it.)

A run asked to play the slice's missions (`--world=valley --mission=<name>`): **No Justice has four
endings, no more**: *arrest* (you take Kett in), *revenge* (Joe kills him), *murder* (you shoot the
man who's given up) and *outside* (Kett killed in the fight, before the shack's door). There is no
"Joe gone" ending (Sean, 2026-11-20, #1114): don't hunt for one. If Joe goes down hurt, your first aid
(hold E by his wound) gets him up, and the cabin waits for him.

## The mission critic: playing blind on the GPU pod (#1853)

(Run once a mission or chunk is finished, one round, a second only if the first fails: the note at the top, #1976.)

When you're told you're the **critic**, you play a mission the way a first-time player does, on a real
graphics card, and the report is what a player would feel. You were given only "You've started a new
game. Play it." (or the beat you start at). Someone else has already started the game for you; its name
is in your prompt (`NAME` below).

**Your eyes are the screen, nothing else:** the screenshots each turn brings back (open every one: they're
images) and `read screen`, which lists exactly the words a player can read now (cards, prompts,
subtitles, the HUD; each with how long it has been up) and the last ones gone (`up_s`: how long each
stayed; `short`: shorter than a reading takes; `overlapped`: what was drawn over it). Never `events`,
`read people/player/all`, `story` or the code: if it wasn't on the screen, you didn't see it.

**Your hands are a player's:** `key NAME [SECONDS]` (a key, as typed: `key W 2` walks forward 2 s, `key E`,
`key Space`, `key Enter`), `hold ACTION` / `release ACTION` (keep a key down across commands: `hold
move_forward`, `hold run`, `hold interact` is E held), `press ACTION [SECONDS]`, `turn DEGREES [PITCH]` (the
mouse: right by DEGREES, up by PITCH), `nod` / `shake` (your head), `wait SECONDS`. Nothing else: no
`goto`, `walk`, `look`, `moment`.

**Turns.** The game runs only while your turn's commands run; between turns it stands still, so take your
time thinking. One turn:

```sh
python3 tools/pod_play.py turn NAME --blind "key W 3" "turn 30" "screenshot road" "wait 2" "read screen"
```

It answers each command, and always ends with a screenshot (`last.jpg`) and `read screen`. The pictures
are saved in `build/play/NAME/<turn>/`: look at them before deciding the next turn. Keep turns short
(a few seconds of game each) around anything that talks or moves, longer on a long walk. If an answer
says the game stopped, send `python3 tools/pod_play.py turn NAME --blind "@restart START"` with the
beat you were at (`opening`, `packed`: the wound just packed, `carried`: at the doctor's door with him on your
shoulder, `door`: at the doctor's with him) and say so in the report. When you're done: `python3 tools/pod_play.py end NAME`.

**30 minutes of real time, then stop** (Sean, #1860). Note the clock (`date`) at your first turn. At 30
minutes stop playing wherever you are, `end NAME`, and write the report with what you have; a run ends
itself at 40 minutes, the valley's load included. One run; never start another.

**Play every choice a beat offers** (#1860). A first-time player takes one branch; you take them all. Play
the act through once your own way. Then, for each beat where the screen offered you choices (a prompt
naming two or three things to do, a "Nod to ... shake to ... or ..."), go back with `@restart START` to the
nearest start and play each choice you didn't take, at least once each, the way that prompt says (held
keys held, tapped keys tapped). Say in the report which choices you played and which you ran out of time
for. The starts: `opening` (a new game), `found` (at the man on the road, before you choose), `packed`
(at him, the wound just bound), `carried` (at the doctor's door with him over your shoulder,
before you knock), `door` (at the doctor's, after the trip). A `@restart` takes about
2 minutes of your 30, `carried` about 6 (he's walked there): use `carried` once, and first of the replays if you didn't
carry him all the way yourself. Budget: about 10 for the first play, the rest for the other choices.

**Find what the story says happened** (#1860). When a card, a line or a prompt says something was done or
is so ("you take him in", "the doctor's seeing to him", "he's in the back"), go and look for it: walk to
where it would be, open the doors, look in the rooms. Report what you found there, and plainly if it
wasn't there or you couldn't reach it.

**A run through several days** (#1879: when your prompt says to play on to a later event, such as the
funeral): play straight on, one way through, no replays of choices; the minutes are your prompt's, not 30. Time
passes only as the game itself lets a player pass it: find out how from the screen. The test keys (Ctrl + a letter)
are refused. If the game leaves you with hours to fill and no way to fill them, that's a finding: say how long.

**After every beat** (a line said to you, a choice, a card, arriving somewhere, a change of scene), write
down in your notes, before your next turn: **"What do I do now?"** and your honest answer from what the
screen told you. If you don't know, write that, and how long you stayed not knowing.

**The critic's report** (`docs/playtests/<date>-<mission>-critic.md`, screenshots copied next to it):
- **What I did**, in order, with game times.
- **The choices**: each choice offered, which start you played it from, and what it did; any you ran
  out of time for.
- **What I looked for**: each thing the story said had happened, where you looked and what was there.
- **What do I do now?**: every beat's question and answer, and each time you didn't know.
- **What I couldn't read**: each line or card that was gone too soon, covered, too small or off where
  you were looking (from `read screen`'s log: its `up_s`, `short`, `overlapped`), and lines you heard
  of but never saw.
- **What people did wrong**, **What broke**, **What was flat or confusing**, **What was fun**.
- **The top three things to fix.** Short sentences; no guesses at causes in the code.

## The report

Write `docs/playtests/<date>.md` (the date `playtest.py start` printed), in plain English, for
the game's director (not a programmer), with your screenshots linked as
`![what it shows](<date>/name.png)`:

- **What I did** — a short story of the session, in order.
- **What broke** — anything that went wrong: a command that did nothing, people stuck or
  walking through walls, a gun that wouldn't fire, things in the wrong place, error-looking
  screens. Say exactly what you did before it.
- **What was flat or confusing** — moments where nothing happened when something should have,
  people who didn't react, things you couldn't tell or work out.
- **What was fun** — moments that felt alive, surprising or Western.
- **The top three things to fix**, most important first.

Be honest and specific. Short sentences. Don't guess at causes in the code.
