# Playtest: No Justice, the hideout, going for the arrest (2026-12-14)

Blind playtest. I had not read the code or the docs, only `tools/playtest.md`.

## How it was run

- Headless, through the dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`.
  No pictures. I played by `read screen`. I used `read people`, `read player`, `read look` and `events` to find
  my way, because headless has no picture. Where something only showed in `events` and not on screen, I say so.
- 21:47 to 22:24 real time (37 minutes). Three games, one after another, never two at once:
  - **Run 1** (game 0-345 s): won the fight, arrested Kett, got the arrest ending.
  - **Run 2** (game 0-245 s): same again, and I tested E by Kett, at the doors and by Joe. The game was
    killed partway through by the machine running out of memory (the kernel's OOM killer; another heavy test
    job shares the box). That was the machine, not the game.
  - **Run 3** (game 0-620 s): I stood in the open to try to get Joe hurt. I got shot down instead and took
    the retry. Then I won, arrested Kett, and went into the jail to look for him.
- I moved with `walk`, `look`, `kick`, `shoot`, `tend`, `press shout`, `key E`, `hold interact`, `key W`.
  I didn't use `goto`, `moment`, `set`, `spawn` or `fight`.

## What I did (run 1, the main one)

- 0 s: I start on the slope with Joe. Joe talks a lot: "Fresh. We are close.", "The red shirt. I want him.
  Not a rope. Not your judge. Him.", "When we have him, don't watch." Good lines. The one instruction,
  "The hideout's over the brow below you. Go up quiet.", is stacked under Joe's lines and goes off after 1-2 s.
- 32-52 s: I crouched and walked about 50 m to the brow. Six men at the camp, about 45 m off. Nothing on
  screen tells you to start shooting. That's fine: it's obvious.
- 58 s: I opened up with the rifle and hit Pete in the chest. The gang shouted "Riders! On the hill!". Kett ran
  for the shack. Joe: "Red shirt's running! The shack!"
- 64 s: "The red shirt's barred himself in the shack." It was buried among three outlaw shouts and "Work the
  lever.", and stayed up less than 2 s.
- 64-85 s: I shot Lew (dead), Boyd (down), Dutch, and Amos. Pete, Dutch and Amos gave up. **I shot Amos twice
  more after he had called "I quit! Don't shoot!"** He died. That was my mistake: the surrender lines are lost
  in the crowd of barks. Joe called me on it later: "His hands were up, Harlan." Good.
- 85 s: "It's quiet out here. The red shirt's barred in the shack. The door's ahead of you, 55 m off, in the
  middle of the front. Force it: kick it (F), right up to it." Clear.
- 90-230 s: **I couldn't find the door.** I went round the west, south and east sides first. The hint "The
  door's round the front, to your left (7 m)" came once, for 2 s, while Kett and Dutch were also talking. In
  the end I found it by scanning the front wall with `read look`, one step at a time. It's a narrow door
  (about 1 m) a little off centre in a short front wall. **About 100 s of game time (several real minutes) lost.**
- 231-241 s: Six kicks. "The bar holds. Again." Kett: "I'll shoot through the door! I will!", "You'll have the
  whole roof down!" Then "The door gives." Great beat.
- 243 s: Kett: "I'm done! I ain't heeled! You're law, ain't you? Then take me in!" **Nothing on screen then
  said "G: bind him".** (Earlier, at 102 s, "He's given up. G: bind him and take him in." showed for 2.5 s,
  but that was about Pete, out in the yard.)
- 267 s: I went in to him and pressed G: "Hands behind your back." Nothing on screen confirmed he was bound.
  I pressed G again (278 s) and got "Wait here.", which is how I guessed the first one had worked.
- 283-295 s: Joe came in: "Look at me. You were at my camp." / "Take him. Go on. See what your badge does."
  Kett: "Bless you, Deputy... I'll come quiet as a lamb." Then: "Walk Kett down to their horses on the
  picket line, east of the shack (13 m). Joe rides home with you." Clear.
- 305 s: G: "Come on. Walk." Kett followed.
- 319 s: About 6 m east of the shack (short of the 13 m it said), a card: "You ride back to Salt Creek, Kett
  tied on his horse between you and Joe. 19 minutes." I was moved to the street in front of the jail.
- 327 s: "Walk him to the jail's door." 330 s: "You lock Kett in a cell. It's over. Kett's in a cell."
  338 s: Joe: "He's yours now. I'm going home to my people." 343 s: "No Justice is over. Kett's in a cell;
  the town will hear who brought him in."

**The arrest ending was reached: in run 1 at 343 s and run 3 at about 420 s.** Run 2 locked Kett up too
(225 s, "No Justice is over" at 238 s) before the machine killed it.

After run 1 my next `walk` (queued before the ride) walked me 2 km from town back to the hideout. That was my
script's doing, not the game's. But at the hideout the horse said "E: ride somewhere", and pressing E gave
"Not without Joe: he's not up with you yet.". Joe had gone home to town, and the mission was over. **I was
stranded 2 km from town with no ride.**

## The checks

**2. Getting Kett out.** Kicking the door works and feels good: 6 kicks in runs 1 and 2, about 9 in run 3.
Kett gives up as soon as it breaks. Binding is G (shout) by him, with your gun away. It worked first time,
but the screen never says to press G after *Kett* gives up, and never says "he's bound". Run 1 left him
"waiting" after the bind; run 2 had him following straight away. So the same key did two different things.

**3. Taking him in: when I didn't know what to do.**
- After the fight: knew (the door line was clear), but couldn't find the door for about 100 s of game time.
- After Kett gave up (243 s) until the horses line (295 s): about 50 s with nothing on screen telling me what
  to do. The instruction only comes once Joe has walked over and said his piece. In run 3 Joe was 66 m away
  and it took about 75 s (307 s to 383 s).
- At the jail: no doubt. It's a step and it's done.

**4. E near a bound Kett.** I tried tapping E and holding it (2.5-3 s) facing him in the shack, in the
doorway, outside facing him, and facing Joe. **He never went free.** Nothing came up on screen when facing
him. Once in the doorway E said "Not now: there's something going on." (it was aimed at a chair: "E: sit
down" kept popping up in the shack). **I found no way to let him go on purpose, and the screen never offers
one.** At the jail door I couldn't test E: the lock happens on its own as you reach the door, about 2-3 s
after "Walk him to the jail's door".

**5. Joe going down.** Joe never went down in three runs. He keeps 6-16 m behind you and takes cover. In
run 3 I stood in the open to draw fire: I was hit twice (foot, then chest) and blacked out at 81 s; Joe
stayed unhurt. **I couldn't test how long he takes to get up after his wound is dressed.** Side note: one of
Joe's rounds passed 0.3 m from me (`events` only).

**6. The end.** The ride home is a card ("19 minutes"); you arrive in front of the jail with Kett and Joe.
Walk up to the door and it's done. The game says "No Justice is over."

**Where Kett actually is.** In run 3 I went into the jail to see him in his cell. Through the front room, then
through an iron door in the cross wall to the back room. Kett was not inside: by his position he was standing
about 2 m **outside the jail's back stone wall**, in the open, still marked as following me. The story says
"Kett's in a cell"; I couldn't find him in one. Then I couldn't get back out of the back room: the iron door's
prompt flickered "E: open the door" / "E: shut the door" every 2 s, and even with it open I stopped dead in
the doorway every time (four tries, also with W held). I stopped there.

## Timeline (run 1, game seconds)

| t (s) | What happened | On screen? |
|---|---|---|
| 2 | "The hideout's over the brow below you. Go up quiet." | yes, about 2.4 s, stacked under Joe |
| 2-21 | Joe's lines about the red shirt | yes |
| 58 | First shot; Pete hit | yes (barks) |
| 59 | Kett runs for the shack | Joe says it |
| 64 | "The red shirt's barred himself in the shack." | under 2 s, among 3 other lines |
| 80-84 | Pete, Dutch, Amos give up; I shoot Amos after he gives up | yes, but lost in the crowd |
| 85 | "It's quiet... Force it: kick it (F)" | yes, about 3 s |
| 102 | "He's given up. G: bind him and take him in." (about Pete) | 2.5 s |
| 113 | Joe: "His hands were up, Harlan." | yes |
| 125 | "The door's round the front, to your left (7 m)." | about 2 s |
| 160, 168 | Dutch and Pete bleed out | Joe says Pete; Dutch `events` only |
| 130-230 | Me hunting for the door | no help on screen |
| 231-241 | Six kicks, door bursts | yes, good |
| 243 | Kett gives up | his line only, no G prompt |
| 267 | G: "Hands behind your back." | no confirmation |
| 295 | "Walk Kett down to their horses..." | yes |
| 305 | G: "Come on. Walk." | yes |
| 319 | Ride card, 19 minutes | yes |
| 327 | "Walk him to the jail's door." | yes |
| 330 | "You lock Kett in a cell. It's over." | yes |
| 343 | "No Justice is over..." | yes, 8.9 s |

Run 3 extra: 52 s hit in the foot; 77 s hit in the chest; 81 s blacked out; 85 s "You come round at the
doctor's, bandaged, 6 hours on... The doctor says you'll be right in a day."; 97 s "Lew's ball. Hit in the
chest. It's your heart. A lung's holed. ... Enter: ride back out with Joe and try it again." Enter put me
back at the start, unhurt, with everyone reset. The retry works.

## What broke

- **Kett isn't in a cell.** After "You lock Kett in a cell" he stands about 2 m behind the jail's back wall,
  outside, still following me (seen with `read people` and `look`).
- **Stuck in the jail's back room.** Once through the iron door in the cross wall I couldn't get back out.
  The prompt flickered between open and shut every 2 s, and I stopped in the doorway each time.
- **Stranded after the ending.** Back at the hideout, the horse says "Not without Joe: he's not up with you
  yet." But Joe has gone home and the mission is over. You can't ride.
- **"Amos shot Amos's hat off"** (`events` only, run 3). A man shot his own hat.
- **Bleeding stops during the ride.** In run 2 I hit Kett in the gut by accident. He lost about 6 ml a second
  before the ride, and pressing on the wound (`tend`, 5 s) only took that from 6.1 to 6.0, with nothing on
  screen. Over the "19 minutes" ride he lost almost nothing. He arrived at 3.8 litres and was jailed alive.
- **Mixed message after getting shot down:** "It's your heart. A lung's holed." and "The doctor says you'll
  be right in a day." on the same screens.
- **Joe speaks after the scene has changed:** I was already "at the doctor's, 6 hours on" when Joe said
  "That is all of them." at the hideout.

## What was flat or confusing

- **Lines are on screen too briefly and stacked three deep.** In the fight, nearly every line was marked
  short (up 0.1-2 s): "Work the lever." 0.1 s, "The red shirt's barred himself in the shack" under 2 s. The
  important lines (instructions, surrenders) look the same as the outlaw barks and drown in them.
- **The shack door is hard to find.** "In the middle of the front" plus a "left/right" hint once is not
  enough when you come up the side. Joe could walk to it, or the hint could repeat while you're near the
  shack.
- **No prompt after Kett gives up, and no confirmation of the bind.** The "G: bind him" line I saw was for
  Pete, 140 s earlier.
- **A long wait after the bind** until Joe has walked over and talked (50-75 s with no direction).
- **The jail is a non-event.** "Walk him to the jail's door" and 2 s later it's done. You never take him
  inside, and Joe's "I can gag him" goes nowhere.
- "Notebook: Home, and sleep." comes up while the job on screen is "take him to the jail".
- Kett: "Jail's across the street, Deputy" when you're placed facing the jail door 7 m away.
- "E: sit down" keeps popping up in the shack while you're dealing with Kett.
- The horse trigger fires about 6 m from the shack, though the line says the picket line is 13 m.

## What was fun

- The opening on the slope: Joe's lines set up the moral choice well ("Not a rope. Not your judge. Him.",
  "When we have him, don't watch.").
- The gang's chatter in the fight feels alive: "Riders! On the hill!", "Kett, you yellow son of a bitch!",
  "There's only two of 'em!", men dragging the wounded, men giving up one by one.
- Joe judges you: "His hands were up, Harlan." and "Pete's gone. Bled out with his hands up." Those hurt in a
  good way.
- Kicking the door in while Kett yells through it is the best beat in the mission.
- Kett's character: whiny and slippery ("Bless you, Deputy... quiet as a lamb", "They'll not keep me").
- Getting shot down gives a clear, quick retry.

## Top three to fix

1. **Kett has to actually be in a cell, and the jail has to work.** He stands outside the back wall, the
   back-room door traps the player, and the lock happens before you reach the door. Let the player walk him in.
2. **Make the instructions readable.** Keep task lines (the door, "G: bind him", surrenders) up long enough,
   apart from the barks. Show "G: bind him" when Kett gives up, and "He's bound" after.
3. **Help find the shack door, and give direction right after the bind.** Repeat the door hint near the
   shack, or have Joe point it out. Don't make the "take him to the horses" step wait for Joe to walk over.
   Also: don't let the horse refuse to ride ("Not without Joe") once the mission is over and Joe has gone.
