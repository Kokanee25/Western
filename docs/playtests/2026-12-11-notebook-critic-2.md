# Mission critic, blind, 2026-12-11 (run 2, the notebook build): pod `nb1847b`

All I was told was "You've started a new game. Play it." I played one path straight through on the GPU pod
(RTX A4000), with the screen and `read screen` as my only eyes. Real time: first turn 14:27 UTC, ended at
15:21 UTC (`end`, clean), 115 turns, $0.25. No crash and no `@restart`. **I did not reach the funeral.** The
last thing the screen told me was to play cards at night. After that hand it never gave me another
direction, and I spent the last 20 minutes lost.

## What I did

- **Day 1, 06:20.** I start in brush by a ranch: a barn, a cabin, trails. The top banner says *"Notebook: Go and
  see. North, past the ford. (J: read it)"*. The subtitle says *"Dawn. A shot, a while back, from down by the
  East Road. North, past the ford."* There's no compass, so I worked out north from the rising sun.
  ![start](2026-12-11-notebook-critic-2/01-dawn-start.jpg)
- I ran up a track and passed a small floating label, *"ford: Salt Creek at a gravel ford"*, without
  stopping. I ended up in open brush with no track. I turned round and saw a saddled horse standing by a tall
  red post, about 30 m back. A floating label read *"Where Harlan finds the sheriff (the opening)"*. That's a
  dev marker, but it's what got me there.
- **~06:40, the sheriff.** He lies by the red post. The prompt: *"Nod to help him (look down, up, down at him),
  shake your head to leave him (look left, right, left). Or kneel and hold E on his wound."* It vanished
  whenever I looked away from him. Then: *"Sheriff: 'Well? Nod or don't, but don't just stand there.'"* I
  nodded, and it said *"Hold E on his wound to press it. E by his horse to take him in, or tap E by him to carry
  him to the doctor's."* I held E twice (the first hold was too short), and it said *"Packed and bound. E by his
  horse to take him in."*
  ![the sheriff](2026-12-11-notebook-critic-2/02-sheriff-on-road.jpg)
- E by the horse brought a card: *"You get him up across his saddle and lead his horse down the East Road into
  town. It's 7 minutes on foot."* That was clear and good.
- **~07:30, Doc's.** *"Townsman: 'Doc, come quick!...'"*, then *"Doctor: 'Somebody packed that wound, and packed it
  right... Come back tonight.'"*, then *"Help Doc get him inside: E to take him up."* I pressed E and the prompt
  went away. The doctor crouched by the steps with his bag and his hands together, and nothing else happened for
  about 30 s. I pressed E twice more and walked closer. Then a black card came up: *"The doctor takes him in.
  His horse is put up at the livery. (Enter: start again)"*, with *"Time running x1.0 at 07:48 (T: faster)"*
  under it. It looked like **game over**. I didn't press Enter. About 8 s later the game carried on.
  ![end card](2026-12-11-notebook-critic-2/03-end-card-start-again.jpg)
- **07:50.** *"The day's your own. Come evening, there's a card game at the New Occidental, on the corner of Main
  Street: its door's on the corner."* The notebook said *"Nothing more to do for him. Tonight, after dark:
  cards..."*. That contradicts the doctor's "Come back tonight".
- I walked the town looking for the New Occidental. Most buildings are blank grey boxes with no signs. I kept
  snagging on porch posts, a wagon, a horse and a plank wall, and I couldn't tell which street was Main Street.
  A horse offered *"E: ride somewhere"*, but its list had only "Your place" and "The widow's place". I pressed Esc.
- **Time.** I pressed T to wait for the evening. **Nothing on screen showed the speed had changed.** I pressed
  again, then opened the notebook and found *"Day 2, half past one at night. Missed the card game. They play
  every night..."*. Stepping the speed back, I lost count, because the presses gave no feedback. The clock ran
  on at the fastest speed while I walked, and the next time I looked it was **Day 5**. (Every T press is listed
  below.)
  ![missed](2026-12-11-notebook-critic-2/04-missed-card-game.jpg)
- **Day 5, ~11:15.** In daylight I found a red two-storey building with **"THE NEW OCCIDENTAL"** painted on its
  front and an open corner door. I went in, quickened to night (overshot again, see below), and at **Day 6,
  00:50** I found three men playing cards. *"Stranger: 'Sit down or move along, mister.'"* *"E: sit down"*
  flashed for 1.5 s. I pressed E and sat in.
  ![cards](2026-12-11-notebook-critic-2/05-card-table.jpg)
- Cards: *"Dealt in. Look down, or hold right-click/LT, to read your cards"* was up for **0.02 s**, covered at once
  by *"Your bet, mister."* My first bet went as "You check" without me doing anything. Looking down showed a fan
  of cards where I could read only the top one. *"Your draw: A/D a card · Space/A mark it · click/RT draw..."*:
  pressing A/D showed no highlight. I stood pat, bet 1 and lost (*"Ha! I knew it. Bluffing on a busted
  hand."*). The barkeep then told the room about it, which was a nice touch. The second hand dealt itself and
  ended with my fold, again without a choice I could see. Hands kept coming. Nothing in the story happened, and
  no prompt said how to get up. E stood me up.
- **Day 6, night.** With no new note, I went back to Doc's, because he'd said "come back". Outside, the night
  was pitch black and I couldn't navigate. I quickened to 08:05 (see below).
- **Day 6, 08:05.** I was beside Doc's. Inside, after a long time bumping into walls in the narrow hall, I found
  **the sheriff on a bed in a back room**: stiff, arms out, hovering a little above the mattress. There was no
  prompt, no line and no doctor. I couldn't tell whether he was alive or dead. I waited about 16 s and nothing
  happened. I couldn't find my way back out of the room, and ended the run at 15:21.
  ![sheriff day 6](2026-12-11-notebook-critic-2/06-sheriff-day6-bed.jpg)

### Every use of T (the quickened clock)
1. Day 1 ~08:00: one press, with no feedback on screen. One more press, with no feedback. Notebook: **Day 2,
   01:30**, "Missed the card game". One press to step back (it seemed to hold at 03:45).
2. Day 2 03:45 to 09:10 (one press, wait, two presses). I meant it to land on normal speed. It didn't: the clock
   ran on fast and I found **Day 5 05:10**. One press: normal at Day 5 11:15.
3. Day 5 11:15 (inside the saloon): one press, wait, two presses. The notebook read 13:35 and then **21:50**,
   still racing. One press: normal at **Day 6 00:50**.
4. Day 6 01:00 to **08:05** (to see my way in the dark). It held.

The skipped days were my doing, but only because no speed showed on screen. Each press looked like nothing.

## What do I do now?

| Beat (game time) | What do I do now? (from the screen) |
|---|---|
| Start, D1 06:20 | Go north past the ford to where a shot came from. Clear, though north is only the sun. |
| Ran past the ford | **Didn't know.** No track, no prompt. About 2 turns (1 min) until I spotted the horse and red post behind me. |
| At the sheriff | Nod or shake, or hold E. Clear, but it showed only while I looked at him. |
| After the nod | Press the wound, then horse or carry. Clear. |
| Holding E | *"Closer: kneel by his wound"* was up 0.35 s. **Not sure the wound was done**: no prompt after release. 2 turns. |
| "Packed and bound" | E by his horse. Clear. |
| Doc's, "Help Doc get him inside: E" | Pressed E; **nothing happened**. 4 turns (~2 min) unsure, pressed E again, walked closer. |
| End card "Enter: start again" | **Thought the game was over.** One turn. |
| D1 07:50 "day's your own" | Go to the New Occidental tonight. The task is clear. **Where it is wasn't**: ~12 turns (~7 min), no signs, grey boxes. |
| Pressed T | **Didn't know whether time was faster.** No readout. |
| D2 "Missed the card game" | Go another night. Clear. |
| D5, found the saloon | Wait for dark and sit in. Clear. |
| At the table | *"E: sit down"* for 1.5 s. Clear if you catch it. |
| Dealt in | **Didn't know how to read or play my cards.** The "look down" hint was gone in 0.02 s. My first bet was made for me. |
| After the hand | **Didn't know.** Hands kept coming, no exit prompt, no story. ~4 turns. |
| After standing up (D6 01:00) | **Didn't know.** The notebook had nothing after Day 2. I guessed "Doc's" from "come back tonight". From there to the end of the run (~20 real minutes) I didn't know. |
| Sheriff on the bed, D6 08:30 | **Didn't know.** No prompt, no line, no doctor. Is he dead? Is there a funeral? Nothing said. |

## Every point where I didn't know what to do

1. **D1 ~06:35, past the ford.** The screen showed open brush and no prompt. The sheriff's first line, *"Hold
   it! Who's that?"*, was up only 2.1 s while I was running. What would have told me: the line staying up
   longer, or a "the shot came from your left" kind of hint.
2. **D1 ~06:45, pressing the wound.** After I let go of E there was no prompt, and *"Closer: kneel by his
   wound"* was up 0.35 s. I didn't know if he was bound. What would have told me: a lasting "Keep holding E
   (n s)" while pressing.
3. **D1 ~07:35, "Help Doc get him inside: E to take him up".** I pressed E, the prompt vanished, and the doctor
   just crouched. Two more E presses did nothing that I could see. What would have told me: an action that
   visibly happens, or a prompt that stays until it does.
4. **D1 07:48, the "(Enter: start again)" card.** It reads as the end of the game. What would have told me: no
   "start again" on a mid-story card, or "the day goes on..." on it.
5. **D1 07:50 to D5, where's the New Occidental?** "On the corner of Main Street" means nothing when no street
   is named and most buildings are blank. It took ~12 turns, and a lucky look at its painted front on Day 5.
   What would have told me: street signs, or a line like "past the store, across from...".
6. **Every T press.** No readout of the clock speed (it showed only once, on the Doc's end card). That's why I
   skipped from Day 1 to Day 6. What would have told me: "Time x30 (T)" staying on screen while it's fast.
7. **D6 ~00:52, the cards.** The how-to-read-your-cards hint was up 0.02 s. A/D showed no selected card. Bets
   were made for me. What would have told me: the hint staying up until I looked down, and the selected card
   lifting.
8. **D6 ~01:00, after cards.** No prompt to leave and no next note. The story said nothing more. What would have
   told me: a note ("Morning: see Doc", "the funeral's at ...") once I'd sat in.
9. **D6 night, outside.** Too dark to find anything; I had to quicken to morning.
10. **D6 08:05 onward, at Doc's.** I found the sheriff on a bed, but nothing on screen said whether he was alive
    or what came next. ~20 real minutes from here to the end without knowing. I never saw a funeral or any word
    of one.

## The choices

Offered: at the sheriff, *nod (help)*, *shake (leave)*, or *hold E on his wound*. Then *E by his horse (take him
in)* or *tap E (carry him)*. At the cards: check, fold or bet, and which cards to draw. I played one path as
asked: nod, press the wound, horse. Then stand pat, bet 1. I played no other branch.

## What I looked for

- "The doctor takes him in": on Day 6 I found him on a bed in a back room at Doc's, alone, posed stiffly and
  hovering above the mattress. I couldn't find the doctor anywhere.
- "His horse is put up at the livery": not looked for (I had no time).
- The New Occidental's card game: there, every night, as promised.

## What I couldn't read

- *"Sheriff: 'Hold it! Who's that?'"*: 2.1 s while I was running.
- *"Sheriff: 'Stranger on a bald-faced sorrel. Rode up easy. Called me friend and shot me.'"*: **1.4 s**, covered
  by *"E: take him up"*. This is the story's key clue and I almost lost it.
- *"Closer: kneel by his wound"*: 0.35 s.
- *"Dealt in. Look down, or hold right-click/LT, to read your cards"*: **0.02 s**, then 0.37 s the second time.
- *"Your bet: 2 to call..."*: 1.27 s, then folded for me.
- *"Loudmouth: 'Ain't no sheriff tonight, boys!'"*: 0.44 s.
- The notebook card (J) was drawn over the top banner, which still showed the older note, so two notes overlap.
- The notebook's day-1 page was up 4.6 s (`short`).
- Floating dev labels in the world ("ford: Salt Creek at a gravel ford", "Where Harlan finds the sheriff (the
  opening)", "Salt Creek (town)") and the red post were useful, but they aren't game text.

## What people did wrong

- The doctor crouched with his hands clasped by the steps and didn't touch the sheriff. Then the sheriff was
  "taken in" off-screen behind a card.
- The sheriff on Day 6 lay stiff, arms out, floating above the bed, with nobody near him.
- At the card table a man stood inside a chair's footprint, clipping it.
- People in town didn't move between Day 1 and Day 2 (the same wagon and horse in the same places).

## What broke

- The T clock speed gave no feedback, and sometimes a press seemed not to register. It ran on at x180 and cost
  me four game days.
- The "Enter: start again" ending card in the middle of the story.
- Movement snagged constantly on porch posts, rails, horses and a wagon. In Doc's narrow hall and doorways I
  spent ~8 turns facing walls.
- Night is almost black outside. I couldn't find my way.

## What was flat or confusing

- Most of the town is untextured grey boxes with no signs. "The corner of Main Street" can't be found.
- The doctor said "Come back tonight". The notebook said "Nothing more to do for him".
- After the card game the story went silent. Nothing told me about the sheriff's fate or a funeral.
- The ride menu offered only "Your place" and "The widow's place", not the town's places.

## What was fun

- Finding the sheriff by the riderless horse at dawn, and his rough lines. Nodding to help felt good.
- The card "You get him up across his saddle and lead his horse... 7 minutes on foot" was simple and strong.
- The New Occidental at night: lamplight, a fiddler and a piano player, men at cards talking over each other.
  After my bluff, the barkeep telling the room *"The new man tried a bluff at cards, right here. Caught with
  nothing in his hand."* That was the best moment.

## The top three things to fix

1. After each beat, the notebook must name the next thing and where. After the cards it went silent. The
   sheriff's fate and the funeral were never put on screen.
2. Show the clock speed on screen whenever it isn't x1 (and confirm each T press). Without it, a player waiting
   for evening loses days.
3. Make places findable: signs on the New Occidental and on Main Street, and keep key lines and prompts up long
   enough to read (the sorrel clue 1.4 s, the cards hint 0.02 s). Also drop "Enter: start again" from the
   mid-story card.
