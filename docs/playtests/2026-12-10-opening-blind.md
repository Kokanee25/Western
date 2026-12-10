# Opening, blind playtest (2026-12-10)

A first-time player, no docs read, playing from "new game" through the dev bridge. Software rendering, 960x540.
The run ended at about t=245 (4 minutes of game time): the game stopped running while I was looking for the sheriff's horse
(see "What broke"). So I got as far as the wound being packed, not as far as the doctor.

## 1. What I did

- **t=0-15: the start.** I came in on open scrub by a fork in a dirt road, a corral and trough to the east, the town a smudge on
  the north-west horizon, a horse far off. The opening card ("Dawn. A shot, a while back, from down by the East Road. North,
  past the ford.") was already gone by my first look at t=9; I only know it from the log.
  ![the first view](2026-12-10/opening_01_start.png)
- **t=15-93: north to the ford (about 80 s).** Walked, then ran, up the road. Found a plain white pole labelled
  "ford: Salt Creek at a gravel ford" in a dry creek bed. That told me I was on track.
  ![the ford post](2026-12-10/opening_06_sign.png)
- **t=93-137: past the ford.** Saw a red post and a horse off to the NE and ran for them. Overshot. The sheriff called
  "Hold it! Who's that?" at t=124 while I was running past; I never saw that line on screen.
- **t=137-190: lost (about 50 s).** Turned back. From where I stood the red post and horse seemed to have vanished; I scanned
  all round at eye level and saw only scrub. The sheriff said "Damn, it burns" and "Sun's coming up. Ain't that something."
  I only found him by tilting the view down and turning round: the red post was right beside me to the NE with a dark lump
  at its foot.
- **t=191-205: the choice.** Got close; he said "Harlan. You're Harlan, from up the creek. I'm shot in the belly. I need the
  doc. You going to help me or not?" with a prompt to nod (help) or shake (leave), or kneel and hold E on his wound.
  He was behind me and under my feet; I had to turn 180 and look steeply down to see him. I nodded at him: it worked first
  time. "Thank God. It won't quit bleeding. Press on it. Hard." Then "Stranger on a bald-faced sorrel. Rode up easy. Called me
  friend and shot me."
  ![the sheriff on the ground, prompt after the nod](2026-12-10/opening_24_nodded.png)
- **t=210-232: pressing the wound (about 20 s).** Crouched, stepped in, held E. "Closer: kneel by his wound" flashed twice,
  but he said "Christ! That's it. Keep on it," and after about 12 s of holding: "That'll hold. My horse is yonder. Get me up
  on him." Prompt: "Packed and bound. E by his horse to take him in."
- **t=232-245: looking for the horse.** Stood up and started turning to find the horse. The game stopped running mid-turn.

## 2. Where I was lost

- **Before the ford (t=15-90, mild).** The only direction was the opening card, which I never saw on screen. "North" means
  nothing without a compass; I happened to start facing north. Nothing in the world pointed me.
- **Finding the sheriff (t=124-190, about a minute, the worst).** He's lying flat in scrub at the height of the grass. From eye
  level he's invisible even a few metres away. His voice gave no sense of where he was (subtitles don't say which way).
  The red post was the only landmark, and from my second spot I couldn't see it at eye level at all. I found him only by
  looking straight down.
- **During the nod.** The prompt says nod "at him", but he was behind me and below; nothing said where he was.

## 3. What I couldn't read

- **The opening card** was gone before I could look (it fired at t=0.1, my first frame was t=9). A player who looks away or
  loads slowly misses the only directions in the game.
- **"Hold it! Who's that?"** came while I was running; I never saw it. Lines while moving fast are easy to miss.
- **The big "Harlan... you going to help me or not?" line** was on screen for a moment, then the prompt took the subtitle
  space; my screenshot two seconds later shows only the prompt, not his line.
- **The prompt after the nod** packs three options into one line ("Hold E on his wound to press it. E by his horse to take him
  in, or tap E by him to carry him to the doctor's"). Hold E vs tap E on the same man is hard to keep straight.
- **"Closer: kneel by his wound"** appeared while I was already crouched and pressing, and pressing still worked. Confusing:
  was I doing it right or not?
- **The ford post's text** is unreadable until you're nearly on it.

## 4. What people did wrong

- **The sheriff** lies crumpled face-down-ish in the road and does not move, turn his head or look at me while talking. His
  voice is the only sign he's alive.
- **The red post** stands right through/next to him like a survey stake. It reads as a debug marker, not part of the West.
- **While pressing the wound** I saw only his boot in close-up, in shadow. No hands, no blood, no sense I was touching him.
  ![pressing the wound: only a boot](2026-12-10/opening_26_press.png)
- **The horse** stood still and calm by the post; fine, but it didn't react to me at all.

## 5. What broke

- **The game stopped running at about t=245.** What I did just before: pressed the wound until "Packed and bound", then sent
  `press crouch_toggle` (to stand), `turn 0 40`, then a screenshot and three more turns with screenshots. The command was
  killed (exit 137) and afterwards nothing answered on the bridge port and no game process was left. I don't know whether the
  game crashed or the test machine killed it. I was told not to restart it, so the run ended there.
- **Things seemed to vanish.** From about 40 m away I saw the red post and horse clearly (south of me); after walking 12 s toward
  them and scanning, they weren't anywhere at eye level. I later found them NE of me, beside me. Either I got badly turned
  around (no compass, no landmarks) or they don't draw at some distances.
  (Its screenshot, opening_10, was lost when the screenshots were trimmed for the repo.)
- **The ford** has a post saying it's a ford but no water.
- **Crouching** printed "revolver put away... (you can't hold it: you haven't got one)" in its reply: harmless, but odd.

## 6. What I couldn't do with the hands I had

- No compass or map, so "North, past the ford" only worked because I started facing north.
- Couldn't tell where a voice came from.
- Couldn't see my own hands or what pressing the wound did; no feedback but his lines.
- I didn't get to try mounting him on the horse or carrying him.

## 7. Verdict: rough (and the run ended early because the game stopped)

The beat itself works when you find it: the nod was understood first time, the wound took a sensible ~12 s, and the sheriff's
lines are good and clear in tone. The road there is the problem.

The three roughest moments:
1. **Finding the sheriff**: a minute lost in scrub with him talking and invisible; found only by looking at my own feet.
   ![finally finding him, by looking straight down](2026-12-10/opening_22_find.png)
2. **The opening card gone before I looked**: the only directions in the game, shown once at t=0.1.
   ![the first view, no card](2026-12-10/opening_01_start.png)
3. **The game stopping** just after "Packed and bound", while I stood up to look for the horse (exit 137, nothing left running).
   ![last frame before it stopped: only his boot](2026-12-10/opening_27_press2.png)

---

## The score against Sean's night (the session that ran it, #1734 step 0)

**How it ran.** On the drawn valley (Vulkan on lavapipe, 960x540), `--world=valley --missions`, a new game. The
playtester used real key events (`key W/E/Space...`: Input events the game reads as typed), held input actions
(`hold move_forward`, `hold run`) and `turn` (the view set straight, not mouse motion), `nod`/`shake`, screenshots,
`events`, and only `read player`'s position and facing; no `goto`, `walk`, `look` or `moment`. The drawn valley needs
~13-14 GB here, more than the container has: 10 GB of swap got it to t≈245, then the whole container was restarted
(the game and the playtester's command killed, exit 137). That took 35 real minutes, so the full opening at this pace
would take hours. So the run reached the packed wound and never reached the horse, the carry, the doctor or the cot.

| Sean's complaint (the opening) | Score | What the playtester said |
|---|---|---|
| The sheriff 350 m off with no sign | **caught** | "Nothing in the world pointed me"; no compass; a minute lost finding him, flat in the grass, found by looking at its feet |
| Standing on top of him to press | **caught (in other words)** | He was "behind me and under my feet", pressing showed "just his boot", "Closer: kneel by his wound" while already kneeling |
| No lines while pressing | **hit but not said** | It got "Christ! That's it" and "That'll hold" from the `events` log, not the screen (its screenshot shows only the boot); it did catch the prompt covering his "help me or not?" line |
| Cards too quick to read | **caught** | The opening card was gone before its first look at t=9 (on screen at t=6.5 in the session's check) |
| The doctor walks to an empty spot, stands on his step | **missed (not reached)** | |
| Enter restarts the game | **missed (not reached)** | |
| The sheriff stiff on the cot | **missed (not reached)** | |

**What it found that Sean didn't:** the sheriff can't be seen from eye level a few metres off (lying flat in the scrub);
voices don't say where they come from; the red post beside him and the white "ford" pole read as debug markers; the
ford has no water; the sheriff never moves or looks at you while he talks; the after-the-nod prompt packs three choices
(hold E / E by the horse / tap E) on one line; "Closer: kneel by his wound" shows while pressing works; no hands or
blood while pressing; a line said while running past never shows.
