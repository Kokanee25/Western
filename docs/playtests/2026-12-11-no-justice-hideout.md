# Playtest: No Justice, the hideout (2026-12-11)

Blind playtest through the dev bridge, software renderer, 960x540. Started with
`--world=valley,--mission=no_justice_hideout,--arrive`. Two runs: the first crashed mid-fight,
the second froze on the way to the shack door. **No ending was reached.**

![From the brow: the shack's rise, dark sky (software renderer)](2026-12-11/brow.png)

## What I did

**Run 1.** The load took about 5 minutes of my time; my first three commands took 5 min 20 s to
answer, and the game's clock read 1.4 s when they did. After loading the screen said "The
hideout's over the brow below you. Go up quiet." and Joe said "Fresh. We are close." and "When we
have him, don't watch." I walked 50 m forward with the rifle and lay down behind a rise. My first
shot hit Pete in the chest and he gave up at once ("Enough! It's yours!"). Kett ran ("Kett! Where
you going?"; Joe: "Red shirt's running! The shack!") and 4 s later the screen said "The red
shirt's barred himself in the shack." After that my shots mostly went into the rise in front of
me. Standing up to shoot got me hit in the pelvis and the gut ("You're bleeding inside. Your
hip's broken."). Tending put my rifle away, but the screen said "Your gun's put away" and `why`
said "(weapon revolver)" although I had the rifle. I crawled 1.4 m and kept shooting. At game time
about 429 s **the game crashed** (signal 11 inside the software renderer's shader compiler, LLVM).
No retry, no reload: the connection dropped.

**Run 2.** The restart loaded much faster (under a minute). I walked 64 m to a better spot and
fought standing, then crouched:

| game s | what happened |
|---|---|
| 2 | "The hideout's over the brow below you. Go up quiet." |
| 31 | In position 36-46 m from the gang, rifle up |
| 47 | Lew hit in the thigh |
| 56 | Amos hit in the abdomen |
| 59 | I'm hit in the abdomen (bleeding a little). Joe: "Harlan! Get down." |
| 67-68 | Pete hit in the chest and hand; 68.5 he gives up ("Alright! Alright! I'm done!") |
| 70.7 | My next queued shot hits Pete in the gut; he goes down: "I'm unarmed!" Amos: "You'll pay for that!" |
| 91 | Boyd hit in the chest |
| 93 | **Pete dies (blood loss).** Joe: "His hands were up, Harlan." Dutch: "Oh God, Pete..." |
| 114 | **Boyd dies (blood loss).** Dutch: "Boyd's dead!" |
| 136-139 | Dutch down ("My leg..."); Amos down and gives up |
| 185 | I run in to 15 m; Lew hides behind a covered wagon; rifle dud ("work the lever") |
| 208-216 | Flank with the revolver; Lew hit in the pelvis; Dutch gives up, Lew gives up |
| 218, 221.5 | Two more shots from me already queued; Joe: "Harlan. Not at me." |
| 219.9 | "It's quiet out here. The red shirt's barred in the shack." then "The red shirt's barred in the shack. The door's ahead of you, 30 m off, in the middle of the front. Force it: kick it (hold E, let go), right up to it." |
| 224 | I give `walk line_shack` |
| — | The command never answered (10 min timeout). The next command never answered either; the log shows two "stalled over 5 s" reports. `playtest.py stop` hung too; I killed the game. |

In run 2, Kett did **not** run to the shack during the fight: he stood unarmed at the gang's spot
the whole time and the "barred in the shack" line only came when the last man gave up.

## The four checks

1. **Men who give up.** Four gave up in run 2 (Pete, Amos, Dutch, Lew), and Pete and Boyd
   in run 1. Nobody in the gang or Joe shot a man with his hands up. The only one shot after
   giving up was Pete, by **me**: a shot I had already lined up went off 2.2 s after his surrender.
   He died of blood loss 22 s later. The game told me through people, not a notice: Pete cried
   "I'm unarmed!", Joe said "His hands were up, Harlan." and Dutch "Oh God, Pete...". I found no
   on-screen line saying "Pete died"; the screen log only keeps the last 20 lines, so I can't be
   sure one wasn't shown. Boyd's death came through Dutch's "Boyd's dead!" on screen. Joe also said
   "Harlan. Not at me." when my last two shots went off after Dutch and Lew quit (no one was hit).
2. **The barred door.** Yes, the screen says where: "The door's ahead of you, 30 m off, in the
   middle of the front. Force it: kick it (hold E, let go), right up to it." Clear and useful. I
   could **not** time reaching it: my walk (to `line_shack`, possibly the wrong place name; the
   world marker nearby said "Outlaw hideout" at 24.7 m) never returned and the game hung. Joe said
   nothing about the door; his lines in the fight were useful though ("That one is empty.", "He is
   loading.", "Left. A man.", "There.").
3. **Cards.** I never saw a card in either run (no ride, no ending). The only full-screen text was
   "Loading…" (log `up_s` 1.58 though it was up for minutes of real time). Bottom-line text: the
   arrival line was up 5.0 s; the door line was still up at 4.65 s when I read it. Gang shouts were
   up 0.01-2.8 s; many were cut off by the next one in under half a second (e.g. "Amos: They got
   Dutch!" 0.01 s, "Dutch: ...Gone." 0.04 s), far too short to read.
4. **Retry and the connection.** I never went down, so no retry was offered. The connection
   dropped twice for other reasons: run 1 crashed (segfault in the software renderer's shader
   compile, about 25 min in); run 2 stopped answering after `walk line_shack` (no answer in 10 min,
   then no answer to anything, and `stop` hung). Slow answers: the first three commands of run 1
   (5 min 20 s, during the load); a single `shoot 1` with the gun put away took ~14 s to answer
   "the gun's put away".

## What broke

- **Crash in run 1** at about game time 429 s, mid-fight, after `look lew head` with the sights up:
  signal 11 in LLVM, called from the software renderer (lavapipe). Possibly only this test machine's
  renderer, but the game died.
- **Hang in run 2** after `walk line_shack` at game 224 s: the walk never finished, the bridge
  never answered again, two stall reports were written
  (`stall_2026-12-11T13-59-54`, `stall_2026-12-11T14-09-58`), and `playtest.py stop` hung.
- "Your gun's put away" after tending, with `why` naming "(weapon revolver)" while the rifle was
  the gun in question.
- First load in run 1: the game clock ran (Joe's lines at 2 s and 8 s) while I couldn't act;
  when the load ended the clock read 225 s.

## What was flat or confusing

- Shooting from behind the rise in run 1: my sight line was clear but the barrel hit the dirt
  (`from_the_barrel`: the ground at 1-5 m). A player would just see shots kick dirt.
- Gang shouts flash past too fast to read when several come at once.
- Run 2: Kett didn't run for the shack until the fight ended; he stood unarmed with the gang.
- No clear word when a man dies apart from his friends' shouts.

## What was fun

- The gang talks like a gang: "Pete's quit on us!", "Keep him busy, I'm going round!",
  "I can't get my head up!", "Amos! Stay in it, you hear?"
- Joe's quiet calls are genuinely useful, and "His hands were up, Harlan." landed hard.
- Wounds feel heavy: a broken hip turns you into a crawler bleeding inside.
- Run 1: the first hit made Pete quit and Kett bolt; it felt like a real gang breaking.

## Top three things to fix

1. The hang after walking toward the shack (and the stop that hung with it): the mission can't be
   finished.
2. The crash in the software renderer mid-fight (check whether it can happen on players' machines).
3. A clear notice when a man who gave up dies, and fight shouts that stay up long enough to read.
