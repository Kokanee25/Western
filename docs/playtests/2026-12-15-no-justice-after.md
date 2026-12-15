# Playtest: No Justice, the hideout, after the fixes (2026-12-15)

Blind playtest. I had not read the code or the docs, only `tools/playtest.md` and yesterday's report (for its format).

## How it was run

- Headless, through the dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures. I played by
  `read screen` (read every 1-3 s around anything that mattered), with `read people`, `read player`, `read look` and
  `events` to find my way. Where something showed only in `events` and not on screen, I say so.
- 03:18 to 03:51 real time (33 minutes). Three games, one after another, never two at once:
  - **Run 1** (game 0-890 s): won the fight with the rifle from the brow, found the door, kicked it in, bound Kett
    before Joe came, took him in: arrest ending at 363 s. Then walked round the jail to find Kett, and got trapped in
    the jail's walled yard (see What broke). Stopped the game.
  - **Run 2** (game 0-615 s): same again, arrest ending at 322 s. Then walked west out of town, found my horse, rode
    home, to the hideout and back to town.
  - **Run 3** (game 0-240 s): got hit early (a broken bone), ran the rifle dry, closed in with the revolver, was shot
    in the chest and went down. Joe was out cold at the time. I saw the doctor's card and the retry prompt, then stopped.
- I moved with `walk`, `look`, `turn`, `key W/S/E/1/4`, `kick`, `shoot`, `hold aim`, `press shout`, `press tend_wounds`,
  `tend`. No `goto`, `moment`, `set`, `spawn` or `fight`.

## What I did (run 1, the main one)

- 0-43 s: Joe's lines on the slope; I crouched and walked ~45 m to the brow. "The hideout's over the brow below you.
  Go up quiet." was up about 5.5 s in all, stacked with Joe's lines.
- 49 s: First rifle shot hit Lew in the chest. Joe: "Red shirt's running! The shack!" 54 s: "The red shirt's barred
  himself in the shack." It stayed up about 5 s (53.8-58.8), sharing the box with "Work the lever." and Joe.
- 57-108 s: I shot Boyd, Pete, Dutch and Amos. Joe was hit ("I am hit." on screen at 74 s). Pete gave up at 76 s ("Alright!
  Alright! I'm done!", up about 3 s among barks), then went down at 84 s and died; at 89 s the screen said "Pete's dead.
  He'd given up." Lew gave up at 91 s, Boyd at 118 s. I did not fire at any man after he gave up.
- 103.5 s: "It's quiet out here. The red shirt's barred in the shack. / The red shirt's barred in the shack. The door's ahead
  of you, 64 m off, in the middle of the front: the side facing the fire. Force it: kick it (F), right up to it. / Joe's down.
  Kneel by his wound and hold E." **Boyd was still armed and shooting** at the time (I hit him again at 108 s; he gave up
  at 118 s). Joe was standing and fighting, not down: I pressed his head wound anyway (`tend`, 0.66 to 0.64 ml/s).
- 123 s and 143 s: the door hint came back ("The door's to your right, 61 m off..." and "ahead of you, 39 m off"), each about
  5 s. From 152 s, when I was 20 m from the shack, it never came again.
- 152-215 s: I went to the west wall first (the side I came from) and scanned it. Solid. Then round the north side: the door
  is in the north wall. Looking at it from 3.3 m: **"F: kick the door"**. About 60 s lost, much less than yesterday's 100 s.
- 223-243 s: Kicking. **Three of my nine kicks were "a miss (nothing within reach)" while "F: kick the door" was on screen**
  (I was 1.4 m from the door). The others: "The bar holds. Again.", Kett's "I'll shoot through the door! I will!", "Quit
  that! You'll have the whole roof down!", "Hold, damn you. Hold!", then "The door gives." at 243 s. Great beat still.
- 248.8 s: Kett: "I'm done! I ain't heeled!...". 254.9 s: **"Kett's given up. G: bind him."** (6 s after he gave up, up 3.9 s).
- 259.6 s: G, with Joe 62 m away: **"Kett's bound. He follows you; G again and he waits." / "Kett's bound. Joe's coming."**
  Then "Joe's on his way (22 m). Kett waits, bound." and "Joe's here. Kett waits, bound." Joe's speech, Kett's "Bless you,
  Deputy", and at 302.3 s "Walk Kett down to their horses on the picket line, east of the shack (13 m). Joe rides home with you."
- 319 s: about 6 m east of the shack door, the ride card. 327 s: "Walk him to the jail's door." 350 s: "You lock Kett in a
  cell." 363.7 s: "No Justice is over. Kett's in a cell; the town will hear who brought him in." (up 8.9 s).
- After: Kett stood at (16.5, 26) behind the jail. Walking round outside, I found him inside the stone walls of the jail's
  back wing (east, south and west walls all between us). So this time **he does look to be inside the jail**. I didn't
  open the iron door (yesterday it trapped me).

## The checks

**1. Instruction lines in the fight.** Much better than yesterday, but not all of them.
- "The red shirt's barred himself in the shack.": about 5 s in run 1 (53.8-58.8 s), about 5 s in run 2 (41.2-46.2 s).
  Readable, though it shares the box with "Work the lever." and Joe's lines.
- The door instruction after the fight: up about 12 s in run 1 (103.5-115.3 s), about 8 s in run 2. It came back twice
  while I was far off. Very readable.
- "He's given up. G: bind him and take him in.": 6.3 s (run 1, 155.7 s, about Boyd/Lew). Clear.
- **Surrender lines are still hit and miss.** Pete's "Alright! Alright! I'm done!" was up about 3 s in a three-line stack of
  barks. Lew's surrender (run 2, at 38 s) and Pete's "Enough! It's yours!" (run 2, 48.3 s) **never showed on screen**:
  `events` only. "Work the lever." took the box instead, and it comes up after every shot for 2-5 s.
- Some lines are cut very short: "Dutch: I'm hit!" 0.0 s, "Boyd: Over there!" 0.1 s; many three-line stacks lasted under 1 s.
- Wrong lines: "It's quiet out here" came while Boyd was still armed and fighting (run 1); "Joe's down. Kneel by his wound
  and hold E." while Joe was on his feet and fighting.

**2. Finding the shack's door.** Better, still not easy.
- The hint says "the side facing the fire". I couldn't tell which side that was: I could not see the fire with `read look`.
  It is the **north** side, the far side from where you come over the brow.
- The hint repeated twice on the way in (123 s, 143 s), but **not once in the last 20 m**, when I was walking round the wrong
  walls (152-215 s, about 60 s with an empty screen).
- **Yes: looking straight at the door from 3.3 m (and from 3.7 m in run 2) brings up "F: kick the door".** But it comes up
  outside a kick's reach: in run 2, at 1.6 m, three kicks in a row missed ("nothing within reach") with the prompt up;
  I had to step to 0.6 m. In run 1, three of nine kicks missed the same way at 1.4 m.

**3. When Kett gives up.**
- **G prompt: yes.** Run 1: "Kett's given up. G: bind him." 6 s after he gave up. Run 2: "He's given up. G: bind him and
  take him in." 9.7 s after he gave up (the screen had only his line and "E: sit down" before that).
- **Bind confirmed: yes.** "Hands behind your back." / "Kett's bound. He follows you; G again and he waits." /
  "Kett's bound. Joe's coming." (but in run 1 the "Hands behind your back." line was only in `events`, gone before my next read).
- **Binding before Joe came (Joe 57-62 m off):** the longest empty screen was **6.1 s** (run 1: 264.5-270.6 s) and **6.0 s**
  (run 2: 221.2-227.2 s and 232.5-238.5 s). **No gap over 10 s.** The screen kept saying where Joe was ("Joe's on his way
  (22 m)", "Joe's here"). But from the bind to "Walk Kett down to their horses" was still **43 s** in both runs
  (259.6-302.3 s; 216.2-259.7 s) of waiting for Joe to walk over and talk. It no longer feels lost, only slow.
- Small contradiction: "He follows you; G again and he waits" and then "Kett waits, bound." (he did follow me when I left).

**4. Riding after the ending: it works.** Run 2: I walked west down the street (crouched, then standing) to x=-110 and back.
At the livery's rail (the place called horse_town) there was no horse and no prompt. My horse was at the **west end of the
street, about 92 m west of the jail**, where "E: ride somewhere" came up. E opened "Ride to: 1 Your place, about 5 min...".
I rode home ("Your place, 5 minutes on. It's 12:17."), then to the hideout, then back to Salt Creek: **no "Not without Joe"
anywhere.** Fixed. Riding back to Salt Creek puts you at the livery, not where the horse was left.

## Timeline (run 1, game seconds)

| t (s) | What happened | On screen? |
|---|---|---|
| 2 | "The hideout's over the brow below you. Go up quiet." | yes, ~5.5 s, stacked with Joe |
| 2-21 | Joe's lines ("Not a rope. Not your judge. Him.", "When we have him, don't watch.") | yes |
| 49 | First shot; Lew hit; Joe: "Red shirt's running! The shack!" | yes (Dutch's "Riders!" `events` only) |
| 54 | "The red shirt's barred himself in the shack." | yes, ~5 s |
| 74 | Joe: "I am hit." | yes, 1.1 s |
| 76 | Pete: "Alright! Alright! I'm done!" | yes, ~3 s in a stack of barks |
| 84 | Pete goes down; dies; "Pete's dead. He'd given up." | yes, ~4 s |
| 91 | Lew gives up; Dutch dies (head) | yes, 2.5 s |
| 103.5 | "It's quiet out here..." + door + "Joe's down..." | yes, door ~12 s; but Boyd still armed, Joe not down |
| 108 | Boyd hit, flees | `events` only |
| 118 | Boyd: "I quit! Don't shoot!"; Joe: "His hands are up." | yes, 4 s |
| 123, 143 | Door hint again | yes, ~5 s each |
| 155.7 | "He's given up. G: bind him and take him in." | yes, 6.3 s |
| 152-215 | Me searching west wall, then north side | screen empty but for Kett's "Stay out!" (5.3 s) |
| 216 | Looking at the door: "F: kick the door" | yes |
| 223-243 | Kicks (3 misses), door gives | yes |
| 248.8 | Kett gives up | his line, 4 s |
| 254.9 | "Kett's given up. G: bind him." | yes, 3.9 s |
| 259.6 | G: "Kett's bound. He follows you..." / "Joe's coming." | yes, ~5 s |
| 264.5-270.6 | nothing | **empty 6.1 s** |
| 270.6 | "Joe's on his way (22 m). Kett waits, bound." | yes, 5.3 s |
| 275.9-281.8 | nothing | **empty 5.9 s** |
| 281.8-302 | "Joe's here", Kett and Joe talk | yes |
| 302.3 | "Walk Kett down to their horses... (13 m)" | yes, ~7 s |
| 319 | Ride card, 19 minutes | yes, ~8 s |
| 327 | "Walk him to the jail's door." | ~2 s, then under Kett's lines (run 2: 6 s under the town drunk) |
| 350 | "You lock Kett in a cell." / "It's over. Kett's in a cell." | yes |
| 363.7 | "No Justice is over..." | yes, 8.9 s |

Run 2 bind stretch: Kett gives up 204.4; G prompt 214.1 (2.0 s up); bound 216.2; empty 221.2-227.2 and 232.5-238.5;
horses line 259.7.

Run 3: 38-40 s I was hit (a broken bone, "Bleeding steady"), packed it ("Packed and bound it with your bandana."). Joe ran
down into the camp on his own, 3-4 m from the outlaws, and went down out cold. 203 s "Hit in the chest. It's pumping. A
lung's holed." 210 s blacked out. 214 s: "You come round at the doctor's, bandaged, 6 hours on. It's 17:54. / Dutch shot
you down. / Your leg's splinted, everything aches. / The doctor says you'll be right in a day." 226 s: "Dutch's ball. Hit in
the chest. It's pumping. A lung's holed. / You went down at the hideout. Enter: ride back out with Joe and try it again."

## What broke

- **Trapped in the jail's back yard (run 1).** After the ending I walked from the street (26.7, 8.1) towards the back of the
  jail and ended up at (27.2, 17.7), inside the stone walls of the jail's yard. I could not get back out: the yard's front
  wall stopped me all along z = 10.8 from x = 19 to 38, the east wall too; jumping didn't help. The walk command kept routing
  me into the same corner (19.5, 10.8). I had to quit the game. I don't know how I got in.
- **"F: kick the door" shows where a kick can't reach.** At 1.4-1.6 m, with the prompt up, kicks miss ("nothing within
  reach"). Six misses over two runs.
- **"It's quiet out here" while a man is still fighting** (run 1, Boyd armed and shooting, 103.5 s).
- **"Joe's down. Kneel by his wound and hold E." while Joe stood and fought** (run 1).
- **Mixed message after going down (run 3), again:** "Your leg's splinted... you'll be right in a day" then "Hit in the
  chest. It's pumping. A lung's holed." The card's last line "Nothing more you can do here." was only in `events` by my next read.
- **The game said my horse was "at the hideout"** (the `ride` answer) after the ride home. The horse was really at the west
  end of the street, not at the livery rail.
- A surrendered man died of a later hit: Pete gave up at 76 s, was hit again and died at ~89 s (run 1). I had stopped
  shooting at him; it may have been crossfire (`events` doesn't say whose ball).

## What was flat or confusing

- **"The side facing the fire"** doesn't help when you can't see the fire. Saying "the north side" or "the far side from the
  brow", or repeating the hint near the shack, would.
- **"Work the lever."** comes up after every single shot and holds the box for 2-5 s, pushing out surrenders and barks.
  A player who has worked a lever once knows.
- **43 s of waiting for Joe after the bind.** No longer an empty screen, but it's still a wait with nothing to do.
- "He follows you; G again and he waits" next to "Kett waits, bound."
- The ride card still fires 6 m from the shack, though the line says 13 m.
- "Walk him to the jail's door" is up 2-6 s, under Kett's and the town drunk's lines; then 2 s later it's done at the door.
- Kett still says "Jail's across the street, Deputy" when you arrive facing the jail door 7 m away.
- The liveryman said "He's gone. This morning." when I walked past. I don't know who he meant.
- "Notebook: Home, and sleep." is up while the job is "take him to the jail" (it changes at the end, fine).
- "E: sit down" pops up in the shack twice while you're binding Kett.

## What was fun

- Joe's lines on the slope still set up the choice well. Joe judging you after: "Dutch's gone. Bled out with his hands up."
- The fight is alive: men drag each other, cover each other, quit one by one, curse Kett ("Kett, you yellow son of a bitch!").
  "That was a good hat, you son of a—" when I shot Lew's hat off.
- Kicking the door in while Kett yells is still the best beat.
- The bind now feels like a moment: "Hands behind your back." / "Kett's bound." / "Joe's coming." / "Joe's here." You
  always know where you are.
- Riding after the mission: the "Ride to:" list with minutes, then the time on arrival, is quick and clear.

## Top three to fix

1. **Get out of the jail yard, and let the walls be one-way-proof.** I walked into the jail's walled back yard after the
   ending and couldn't get out; I had to quit.
2. **Make the door easy to find and kick:** name the side plainly (north, or "the far side, by the fire"), repeat the hint
   when you're near the shack on the wrong side, and only show "F: kick the door" when a kick will land (or let it land from
   where the prompt shows).
3. **Keep the fight's key lines on screen and true:** show every surrender, don't let "Work the lever." crowd them out, and
   don't say "It's quiet" or "Joe's down" when it isn't so.
