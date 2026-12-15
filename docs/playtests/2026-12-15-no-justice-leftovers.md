# Playtest: No Justice, the hideout's leftovers (2026-12-15, afternoon)

Blind playtest. I had not read the code or the docs, only `tools/playtest.md` and this morning's report (for its format).

## How it was run

- Headless, through the dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures. I played by
  `read screen`, with `read people`, `events`, `read look` and `read player` to find my way. Where something showed only in
  `events`, I say so.
- 11:17 to 11:45 real time (28 minutes of play; report after). Two games, one after the other, never two at once:
  - **Run 1** (game 0-~370 s): shot Kett in the left thigh with my first rifle shot (from the brow), won the fight, kicked
    the door in, bound Kett, waited for Joe, walked to the horses: the ride card came. **Then the game stopped answering**
    (my own fault, see below), so I never saw the jail in this run and had to stop the game by its process id
    (`bridge.py stop` timed out too).
  - **Run 2** (game 0-578 s): shot at Kett's left thigh again; won the fight; Kett was "down in the dirt, alive"; bound him,
    waited for Joe, saw the bleeding warning, pressed on his wound, carried him: **he bled to death in my arms** at 293.7 s.
    No ending came and Joe would not come to the horse, so I used **`goto jail`** (the only goto of the session) to do the
    walk round the jail.
- **Not tested: run 3** (getting shot down and reading the doctor's screen). I ran out of time after the stuck game.
- I moved with `walk`, `look`, `key W/E/G`, `kick`, `shoot`, `hold aim`, `press reload`, `press crouch_toggle`, `tend`.
  One `goto jail` (run 2, after the mission had stalled). No `moment`, `set`, `spawn` or `fight`.

## What I did

**Run 1**
- 0-48 s: Joe's lines on the slope; crouched and walked 42 m to the brow; drew the rifle.
- 59 s: first shot, aimed at Kett's left thigh: `events` "kett hit in the thigh_l". Joe: "Red shirt's running! The shack!"
- 72 s: "The red shirt's barred himself in the shack." 73-89 s: I shot Pete, Boyd, Amos, Dutch. Pete gave up at 77 s,
  Boyd 81 s, Amos 83 s (then out cold, bled out at 95 s), Dutch and Lew at 88.6-88.7 s.
- 92.8 s: "It's quiet out here. The red shirt's barred in the shack. / The red shirt's barred in the shack. The door's ahead
  of you, 67 m off, in the middle of the north side, facing the fire. Force it: kick it (F), right up to it." / Joe: "He's
  barred the door. Kick it in."
- 112.8 s and 132.8 s: the door hint again (61 m, 33 m). 140-147 s: "He's given up. G: bind him and take him in.", "Lew's
  given up. G: bind him.", "Boyd's given up. G: bind him." stacked.
- ~200 s: found the door (x ≈ -442.6 on the north wall). At 1.2 m: **"Closer, right up to it: then F to kick the door."**
  At 0.9 m every kick landed: "it gave (barely)", "(it's going)", "(near gone)", then "it burst in" at 216 s.
- 219 s: Kett: "I'm done! I ain't heeled!..." 232.8 s "Kett's given up. G: bind him." 236.6 s G: "Kett's bound. He follows
  you; G again and he waits." / "Kett's bound. Joe's coming." ("Hands behind your back." was `events`-only again).
- 247.6 s "Joe's on his way (18 m). Kett waits, bound." 257-277 s Kett and Joe talk. 277.9 s "Walk Kett down to their horses
  on the picket line, east of the shack (13 m). Joe rides home with you."
- ~360 s: walking east out of the shack door, at (-436.6, 2020.3) (about 6 m from the door): "You ride back to Salt Creek, Kett
  tied on his horse between you and Joe. 19 minutes." **No word about Kett's thigh wound anywhere before the ride.**
- My next queued `walk` pointed at a spot by the shack, but I was now in town: the game walked me toward the hideout and
  answered nothing else for 4+ minutes. I stopped it. (A bridge trap, not the game's fault.)

**Run 2**
- 34.8 s: first shot at Kett's left thigh (I didn't catch the hit line in `events`; he ended with 2 wounds). Dutch was seen
  dragging Kett at 59 s.
- 40-88 s: Pete down and dead (bled out 80 s), Amos dead (70 s), Boyd gave up 66.9 s, Dutch 87.1 s, Lew 88.1 s. Reloaded once.
- 92.1 s: "It's quiet. The red shirt's down in the dirt, alive. / The red shirt's down in the dirt, alive. Go to him."
- 142.3 s Kett gave up; 147.5 s "He's given up. G: bind him and take him in." 155.7 s bound; Joe came; 190.7 s "Walk Kett down
  to their horses... (18 m)". 220.7 s Joe: "Down to the horses, Harlan." (12 m).
- 216.9 s I probed his bleeding (`tend kett 0.3`): **7.93 ml/s, on hand_r**.
- 226.7 s, walking toward the horses: **"He'll not live to town bleeding like that: press on it. Kneel by his wound and hold
  E."** (again at 238.7 s). The ride did not start. Kett was not following: he had gone **out cold** where he stood.
- 249-277 s: pressed on his wound 8 s then 15 s: 7.22 → 7.06, then 6.96 → 6.68 ml/s, both times on **hand_r**. Barely helped.
- 282 s: "E: take him up". I carried him toward the horses. **293.7 s: "kett died (blood_loss)" — `events` only. Nothing on
  the screen, then or in the next 10 s. No ending card, no Joe line.**
- 345 s at my horse (horse_hideout): "Not without Joe: he's not up with you yet." Waited 20 s: Joe stayed at the shack, 137 m
  off. Stuck. Used `goto jail` at 377 s for the jail walk.

## The checks

**1. "It's quiet" and "Joe's down" in the fight**
- Run 1: "It's quiet out here..." at **92.8 s**. At that moment every outlaw had given up, was out cold or dead (Pete, Boyd,
  Dutch, Lew surrendered; Amos surrendered and out cold); none armed. **Correct.**
- Run 2: "It's quiet. The red shirt's down in the dirt, alive." at **92.1 s**, 4 s after Lew (the last armed man) gave up.
  Boyd, Dutch, Lew surrendered; Pete and Amos dead. **Correct.**
- **"Joe's down. Kneel by his wound and hold E." never came** in either run. Joe was never hit (0 wounds all game), so it
  would have been wrong if it had. Not tested: Joe actually going down.
- "Work the lever." — it still comes after shots, but in these runs it was up only 0.1-1.2 s each time (58.8 s 0.8 s; 59.6 s
  1.2 s; 88.4 s ~0.2 s; run 2 40.8 s 0.55 s; 84.8 s 0.52 s), and it sat **on top of** other lines in the same box: "Work the
  lever. / Dutch: "That's it, boys. Throw 'em down." / Lew: "I quit! Don't shoot!"" (88.7 s). It never pushed a surrender
  off screen this time: every surrender I saw in `events` was also on screen (Pete 77.0 s, Boyd 81.1 s, Amos 83.1 s, Dutch and
  Lew 88.5 s), though mostly in three-line stacks for 1.5-3.5 s. It's still noise: I fired again within ~2 s each time.
- Other instruction lines: "The red shirt's barred himself in the shack." about 3 s alone (72.0-75.0 s) then stacked under
  Pete's "I'm hit!". The door instruction after "It's quiet": about 9 s (92.8-102 s). The three "G: bind him" lines at
  140-147 s flickered through a stack, 0.2-3.5 s each.

**2. Kett wounded on the ride**
- **Run 1 (thigh hit, still walking): no warning at all.** The ride card came at the horses and Kett rode off. I never saw
  whether he reached the jail (the game stopped answering).
- **Run 2 (bleeding 7.9 ml/s): the warning shows and holds the ride.** "He'll not live to town bleeding like that: press on it.
  Kneel by his wound and hold E." (226.7 s, again 238.7 s, each ~5-7.5 s up). The ride didn't start. Good.
- **But pressing on it did almost nothing**: 23 s of `tend` took him from 7.22 to 6.68 ml/s, always on **hand_r**. I couldn't
  choose another wound. Whatever was bleeding him out (my thigh shot?) wasn't the one the hands went to, or a hand can't be
  stopped by pressure. There was no other offer (no "tie a belt", no "his leg").
- **He went out cold and then died unseen.** "kett died (blood_loss)" at 293.7 s while I carried him: **nothing on screen**.
  The mission didn't end (none of the four endings came), Joe stayed at the shack, and the horse said "Not without Joe". The
  run was stuck. (By the rules, Kett dying after he gave up isn't any of the four endings; something should still close it.)

**3. The jail's walled back yard** (run 2, after `goto jail`)
- Gates: `walk jail_gate0_out` → `jail_gate0_in` → `jail_yard` (23, 29) and back out to the street: fine (street gate at
  x = 31.6, z 8.5 → 12). Same through the rear lane gate (27.6, 49.7 → 46.2) and back: fine.
- With plain keys: from the street at gate0 facing south, `key W 4` took me in to (31.6, 19.5); facing north `key W 5` took me
  back out to (31.6, 7.1). **Fine, no door trouble.**
- **The way in that isn't a gate: `walk` goes straight through the yard's front wall.** From the street at (26.7, 8.1), `walk
  27.2 17.7` arrived inside the yard after **9.6 m: the straight line, through the wall at z ≈ 10.8.** From inside, `key W`
  north stops me dead at **(27.2, 10.8)** and **(26.7, 10.8)** against "valley_jail/yard_front" stone. From the street, `key W`
  south stops me at (26.7, 9.75) against the same wall's outside. So the wall is solid both ways to keys, but the `walk`
  command crosses it (both ways this time: `walk 26.7 8.1` from inside also came back out through it, 9.6 m and 2.7 m).
  That is very likely how I got trapped this morning. A player on keys can only get in by the gates, and can get out by them.
- West from the yard, `key W` toward the back wing stopped at (18.9, 17.7) against "valley_jail/east" stone. I **did not find
  or try the back room's iron door** (out of time).

**4. The doctor's screen after going down** — **not tested** (no time for run 3).

## What broke

- **Kett bled to death unseen and the mission hung (run 2).** He gave up, was bound, went out cold beside the shack, died
  while I carried him to the horses. `events` only: "kett died (blood_loss)". No line, no ending; Joe stayed 137 m away at the
  shack and the horse said "Not without Joe: he's not up with you yet." I couldn't go on without `goto`.
- **Pressing on Kett's wound barely slowed it** (7.9 → 6.7 ml/s over 23 s), and always went to his right hand.
- **Run 1: a thigh-shot Kett got no warning** and the ride card came as usual. I don't know if he lived (see below).
- **The bridge's `walk` goes through the jail yard's front wall** (both ways). Keys can't. (Probably this morning's trap.)
- The ride card still fires about 6 m from the shack door, while the line says the horses are 12-18 m off.
- (Bridge, not the game: a `walk` sent after the ride card, aimed at a point by the hideout, made the game walk me back from
  town and answer nothing for 4+ minutes; `bridge.py stop` timed out; I stopped the process by its id.)

## What was flat or confusing

- "Kett's bound. He follows you; G again and he waits." then "Kett waits, bound." — still both.
- "He'll not live to town bleeding like that" tells you to press, but the pressing doesn't visibly work and nothing says how
  he's doing after (no "that's slowed it", no "it's no good").
- "Work the lever." after nearly every shot, in the same box as surrenders.
- "Hands behind your back." on binding was `events`-only again.
- "Closer, right up to it: then F to kick the door." at 1.2 m is clear and the kicks from 0.9 m all landed. Better than this
  morning.

## Top three to fix

1. **A dying prisoner must be seen and must end somewhere:** say when Kett goes out cold and when he dies, and close the
   mission (or let Joe come and ride) instead of hanging at "Not without Joe".
2. **Make pressing on his wound work on the wound that's killing him** (or say what will), and warn about a thigh wound
   before the ride too.
3. **Close the jail yard's front wall to `walk`** (or open a way) so nobody ends up behind it; the gates themselves work.
