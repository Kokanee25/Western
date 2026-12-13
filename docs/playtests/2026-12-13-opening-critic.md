# Opening, played blind: the critic (2026-12-13)

Played on the GPU pod (play `opening1869`, RTX A5000, 27 min, 62 turns, 3 game starts), blind: only the
screenshots and `read screen`. Real time 15:36 to 15:59 UTC. Screenshots: `2026-12-13-opening-critic/`.

## What I did

- **Start (game clock "10:00"; banner "Day 1, noon by the watch").** On my porch, looking out over scrub.
  Banner at top: "Notebook: Town by noon: down my track over the ford to the East Road, and west along it."
  Below it "Day 1, noon by the watch", while the notebook page itself (J) says "ten o'clock in the morning"
  and the dev line at the bottom says "Time running x0.25 at 10:00". ([01](2026-12-13-opening-critic/01-start-porch.jpg), [02](2026-12-13-opening-critic/02-notebook-ten-oclock.jpg))
- Read the notebook: supply day, the list (coffee, flour 25 lb, lamp oil, cartridges .45, a hinge for the barn door).
- E: wash at the porch: "Cold water off the spring. The mirror's no kinder than it was last month." Nice.
- Walked to my horse by the track. "E: ride somewhere" flashed (1.5 s) and went as I passed; E gave
  "Not now: there's something here to see through." ([03](2026-12-13-opening-critic/03-horse-not-now.jpg))
  Nothing had happened yet as far as I could see, so this read as the game refusing for no reason.
- Got stuck behind the horse for a whole 30 s walk (W held, no movement) until I sidestepped.
- **About 10:10** while walking down the track: "A shot. Down by the East Road, where your track meets it:
  the way to town. Hold Tab to look toward it." (up 10 s) and the notebook changed to "Go and see. It's on my
  way" with "ten past ten in the morning by the watch". I only read it after the fact (it came and went inside
  a 20 s walk).
- Held Tab twice (about 5 s and about 10 s after the line was gone): **the view did not turn** either time; the
  picture before, during and after was the same apart from a slight pitch change. I can't say if it would have
  turned in the first seconds after the shot.
- Lost the track (it bends; I walked straight), found it again by a tiny figure on the horizon, then a
  signpost, a cutting, and at the junction a horse and a man lying in the road. Next to him a **tall red
  pillar and floating text "Where Harlan finds the sheriff (the openi…"**. ([04](2026-12-13-opening-critic/04-red-marker-at-sheriff.jpg))
- Sheriff: "Hold it! Who's that?" then "Harlan. You're Harlan, from up the creek. I'm shot in the belly…
  You going to help me or not?" with the choice: nod / shake / kneel and hold E. ([05](2026-12-13-opening-critic/05-choice-prompt.jpg))
- **Nodded.** "Thank God. It won't quit bleeding. Press on it. Hard." Then a stack of four lines at once
  ([06](2026-12-13-opening-critic/06-stacked-prompts-after-nod.jpg)). Crouched (C), looked at his belly, held E:
  "Packing the wound" bar ([07](2026-12-13-opening-critic/07-packing-wound.jpg)); took about 8-10 s held in
  all. He told me who shot him ("Stranger on a bald-faced sorrel… Called me friend and shot me").
  "That'll hold. My horse is yonder. Get me up on him."
- Walked to his horse, E: card "You get him up across his saddle and lead his horse down the East Road into
  town. It's 7 minutes on foot." **The trip was skipped by a black card of about 8 s.**
- **Arrived at the doctor's (about 10:20-ish by the clock; no clock shown).** The sheriff was **standing and
  walking** in front of the steps ([08](2026-12-13-opening-critic/08-sheriff-standing-at-doctors.jpg)), then
  dropped face-down in the dirt. No horse near him. Doctor: "Shot in the belly. Help me get him up the steps."
  E on him: "Somebody packed that wound, and packed it right. That's bought him some hours." Then "Help Doc get
  him inside: tap E at him to take him up, carry him in after Doc and let him down there."
- Picked him up (two E tries: the first was too far away and gave nothing). Carried him up the steps, round
  the doctor who was standing behind the open door, down a narrow hall, into a room with two iron beds,
  and E: "Doctor: Leave him with me now. Come back tonight." ([09](2026-12-13-opening-critic/09-carried-body-fills-view.jpg))
- **Card at 11:37 (dev clock; notebook "a quarter to twelve in the morning")**: "The doctor takes him in. His
  horse is put up at the livery. The rest of the day's your own. Tonight there's a card game at the New
  Occidental, on the corner of Main Street." with "(any key: go on)". ([10](2026-12-13-opening-critic/10-stuck-card.jpg))
  **It never went away**: Space, Enter, E, A, W, Q, ui_accept, Escape (Escape opened Options on top of it).
  Over 50 s. The first play ended there.

## The choices

| Offered | From | What it did |
|---|---|---|
| Nod to help | opening (my play) | He thanks you and asks for pressure; the press/carry/horse prompts follow. |
| Kneel and hold E on the wound | opening, after nodding | Packing bar, "Packed and bound"; doctor later credits it ("bought him some hours"). |
| E by his horse | opening | Card, then at the doctor's (above). |
| Shake your head | `found` | "You'd leave a man in the road? Then go on. Damn you." The prompt "Hold E: press on the wound" stayed up after the shake. Walking away: "Harlan! HARLAN!", then card "You leave him on the road. Later that morning a freighter… hauls him into town in the back of his wagon." (10 s), then "(Enter: start the opening again. Any other key: go on.)" with "(any key: go on)" under it, and again **no key moved it on** (Space, W). |
| Tap E at him to carry him | `found` | He's on my shoulder; prompt "Carry him to the doctor's in town, **east** along the road". I walked about 25 s with him and lost the road; didn't reach town (time). |
| Kneel and hold E **without** nodding first | not played | ran out of time |
| Carry on foot all the way into town; `packed` and `door` starts | not played | ran out of time |

## What I looked for

- "His horse is put up at the livery": didn't look (the card wouldn't let me go).
- "The doctor takes him in": I'd just put him down myself by the bed; the doctor was not in the room with
  him when the card came up (he had been behind the front door).
- "He's at the doctor's" on arrival: he was out in the street, first on his feet, then lying in the dirt; his
  horse wasn't with him (a horse was standing further down the street).

## What do I do now?

- Start: go to town by noon, down the track, over the ford, west on the East Road. Clear, from the banner and
  notebook. But noon vs ten o'clock confused me about how much time I had.
- At my horse ("Not now: there's something here to see through"): **didn't know** what was meant; I walked on.
  About 40 s not knowing, until the shot.
- After the shot: go to the junction. Clear in words; not clear on the ground (the track bends, I left it).
  About a minute unsure until I spotted the signpost.
- At the sheriff: clear (nod/shake/kneel).
- After the nod: four lines at once; I knew to press the wound, but "kneel" has no key named (I guessed C).
- After packing: "Get me up on him" / "E by his horse": clear, but the prompt was gone in 2 s.
- At the doctor's: "Help me get him up the steps" - clear what, not how, until the next line 6 s later.
- Carrying him inside: "carry him in after Doc" - **didn't know where**: the doctor wasn't leading anywhere I
  could see. About a minute wandering the hall before I found a room with beds.
- Final card: "rest of the day's your own; card game tonight". Clear, but I couldn't get past the card.
- Notebook after all this still read "Town by noon…" and the shopping list; nothing about the sheriff, the
  doctor's "come back tonight", or the card game.

## What I couldn't read

- The very first banner ("Town by noon…") was marked short (4 s) because it was replaced when I opened the book.
- "E: wash" at the start sat under the dev line "Time running x0.25 at 10:00" and was hard to read.
- "E: ride somewhere": up 1.5 s.
- The choice prompt "Nod to help him…": up 3.3 s before the next line replaced it; the one after the nod was
  stacked with three other lines (4.0 s, marked short).
- "Sheriff: That'll hold. My horse is yonder…" with "Packed and bound…": 5.8 s, short; "Packed and bound" alone 2 s.
- "Doctor: Shot in the belly…" replaced after 0.02 s by the next line the second time; the "Help Doc get him
  inside" line 8.7 s.
- "E: take him up" / "E: put him down": under 1 s each.
- "E: sleep till morning (saves the game)" came up for 2 s by the patient's bed in the doctor's.
- "E: shut the door" appeared behind the stuck card, overlapped.
- The shot itself: I only have the words; I couldn't tell where it came from on screen.

## What people did wrong

- The sheriff stood up and walked about at the doctor's steps after being brought in "across his saddle", then fell flat.
- The doctor knelt by the sheriff with his hands in the air, not on him; then went in and stood behind the front
  door, in the way, rather than leading me to a room.
- The sheriff lay face-down while the doctor talked about his belly wound.

## What broke

- **"(any key: go on)" cards could not be passed** after both the doctor's card and the leave-him card. Both runs dead-ended there.
- A tall red pillar and floating label "Where Harlan finds the sheriff (the openi…" stand in the road at the sheriff.
- Tab ("look toward it") did not turn the view either time I tried (5-10 s after the line).
- Stuck walking into my own horse for 30 s.
- Direction: the notebook says town is **west** along the East Road; the carry prompt says the doctor's is **east** along the road.
- Time: "Day 1, noon by the watch" on the first banner vs "ten o'clock" in the book and "10:00" on the clock.
- After shaking my head, "Hold E: press on the wound" stayed up.
- At the doctor's, a bed offered "E: sleep till morning (saves the game)" right next to the patient.

## What was flat or confusing

- The trip into town is a black card ("It's 7 minutes on foot"). By horse I never walked into town at all; I went
  from the junction to the doctor's steps in 8 s. Real time from first moment to the doctor's: about 4 minutes of game
  (10:00 to about 10:20), about 12 minutes of mine, most of it finding the junction.
- My horse refusing me "Not now: there's something here to see through" before anything has happened.
- Too much text at once around the sheriff: the old prompt, his line and a three-way instruction stacked.
- The carried man fills half the view with a blurry low-detail shoulder and bandage.
- The doctor's street scene looked dark and plain, with big grey blank walls behind.
- The notebook never records what happened.

## What was fun

- Washing at the spring and the dry mirror line. The notebook with the shopping list is a lovely touch.
- The plain open land, the track and signpost, finding the man by his horse in the road.
- The nod/shake by moving your head: simple and it worked first time.
- Packing the wound by holding E on it, and the doctor noticing later ("packed it right").
- The sheriff's lines are good: "Called me friend and shot me." "You'd leave a man in the road? Then go on. Damn you."

## The top three things to fix

1. The "(any key: go on)" cards don't go on with any key; both endings I reached stop the game there.
2. The red pillar and its floating label stand in the world where the sheriff lies.
3. The sheriff walks about at the doctor's after arriving across his saddle, and the instructions disagree with
   each other (noon vs ten, west vs east; "carry him in after Doc" with no doctor to follow).

## After the run (the building session, not the critic)

Fixed in the same PR (#1869), each with a test:
- **The waiting cards** never saw a key in the real game: the world (and an act's card) is drawn in the
  GameViewport, a bare SubViewport that gets no input events, so `Act._input` only ever ran in tests. Acts now
  read the window's input too (`Act._card_key`; `test_a_card_in_the_game_s_viewport_goes_on_a_key` fails without it).
  This was there since #1845's waiting cards, on PC too; it also kept the notebook's "sheriff in" entry from coming.
- **The red post** over the sheriff: places of category `mission` get no greybox post.
- **"Noon by the watch"**: the notebook wrote supply day at the clock's default noon before the act set ten; the
  entry now waits for the act's `sheriff.morning`.
- **"East along the road"** with him on your shoulder: west (town is west of the junction).
- **The sheriff up and walking at the doctor's steps**: fresh-shot he'd lost little, and a hurt man's brain gets him
  up; `keep_down` on him on the road and at the doctor's.
- **Your horse's refusal** before the shot: "Not today: you walk in. Down the track to the East Road."
- **Tab after the shot**: a heard sound was kept 6 s, shorter than the cue telling you to hold Tab; 15 s now, and
  the test holds Tab 10 s after the shot and sees the view turn to it.

Left as they were (not this step's): the stacked prompts after the nod, "Hold E: press on the wound" after a
shake, the doctor kneeling with his hands up and standing behind his door, the bed's "sleep till morning" by the
patient, the track's bend (it's on the ground; the signpost was found), the carried man filling the view.
