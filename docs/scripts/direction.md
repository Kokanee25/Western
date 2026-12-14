# The direction pass (#1874): who tells Harlan what to do next, at every beat

**Status: Script OK** (Sean, #1915, 2026-12-14: the lines as written; Kett's camp **A**, the stand-off, its own step on
#1887; the doctor's at sundown **A**, kept). **Wired** (#1874 step 5): each line is in its owner (see "Where each line
lives" at the end); this page is their copy for reading. Change a line in its owner's data and here.

**The rules this pass follows** (Sean, 2026-12-11, #1874):
- At every point where the player has to act (go somewhere, do something, wait, sleep), **a person says so**, in
  his own words: plain, short and true to 1882. A card or prompt may say *how* (the key), never *what*.
- **Every important instruction is said twice**: once when it's given, and once more in other words if the player
  hasn't done it after the stall time ("again, after N s"; PROPOSED numbers, to be felt in play).
- **The notebook writes what a person said** (#1847, #1903): each entry below that changes is listed under its act.
- CANON R11: a townsman never says Harlan's name. Townsfolk say "mister" or "Deputy". Only the sheriff, the doctor
  and Joe call him Harlan, as their built lines already do. R5: Joe is never a joke and never a prop.
  R4: no slurs are added. No new voiced lines: all text until the voices (#836).
- Sources: the four scripts (`sheriff_road.json`, `no_law.json`, `no_justice.json`, `town.json`'s scenes), the
  built lines in `config/moments/`, `config/cues.json`, `config/notebook.json`, CANON §2, §3, §12 and VOICES
  (the doctor, Joe, the foreman, "Who knows what"), Sean's C on #1874, #1850, #1869, #1876, #1887, and the
  December blind playtests (`docs/playtests/2026-12-03-slice-whole.md` to `2026-12-13-opening-critic.md`).

**Marks:** ✓ a person says it clearly now · ✗ nobody says it (or only a card or prompt does) · ~ said, but unclear
or contradicted · ⏱ said at the wrong time (too early, too late, or gone before it can be read).

---

## Act 1. The sheriff on the road (day 1, 10:00 to noon; `the_sheriff`)

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 1.1 | Do a chore or two, then set out for town | Only the notebook (`home`) | ✗ (nobody at home; that's right: Harlan lives alone) | Nobody: the notebook says it, and the list is his. The horse's refusal becomes Harlan's own thought: "Not today. The mare's shy a shoe; you walk in." (was "Not today: you walk in. Down the track to the East Road.") | After 5 min the shot comes anyway (built) |
| 1.2 | Go toward the shot, down the track to the East Road | Only the cue card (`cue.shot`, 7 s) | ✗ the critic read it after it had gone and lost the track | **The sheriff calls for help, heard down the road** (a real voice placed at him, from the shot until you're within the hail): "Hello the road! ... I'm shot! Somebody!" | Every ~20 s, fainter as he weakens: "Down here! On the road!" · weak: "Somebody... please." |
| 1.3 | Answer him: nod or shake | Sheriff, `ask` and `ask_again` (built) | ✓ | (built) | (built) "Well? Nod or don't, but don't just stand there." |
| 1.4 | Press on the wound until it's packed | Sheriff, `nod` (built): "Press on it. Hard." | ✓ | (built) | **new**, 15 s after the nod with no hand on him: "Your hand, man. Here. Press, damn it." · weak: "Press... on it." |
| 1.5 | Get him up on his horse | Sheriff, `packed` (built): "My horse is yonder. Get me up on him." | ⏱ the line was up 1.4 s and lost under prompts | (built) | **new**, after 20 s: "The horse. I can't sit him by myself." |
| 1.6 | Lead the horse into town (or carry him there) | A card only; the carry prompt says **east**, the notebook says **west** | ~ (contradiction) | **new**, as he's put across the saddle: "Doc's. Main Street. Get me there." · carried: "Doc's... west, into town." | **new**, if you lead off the wrong way or stand 30 s: "West, Harlan. Town's west." |
| 1.7 | Get him up the steps and inside | Doctor, `doctor` (built): "Help me get him up the steps." | ~ the critic didn't know where to take him | (built), then **new**, the doctor going ahead of you: "Bring him in. Through here." | **new**, after 15 s: "In here, man. The cot by the window." |
| 1.8 | **Go to the New Occidental tonight** (Sean's C, the duty) | Doctor `doctor_done`: "Come back tonight", and a card: "The rest of the day's your own. Tonight there's a card game at the New Occidental" | ~ two places tonight, and the reason is only on a card | **new**, sheriff (care good or poor), gripping Harlan's arm on the cot: "The New Occidental... tonight. A man's waiting on me. Go in my place. Tell him I'm... held up." · weak: "Occidental. Tonight. A man... Go for me." · then the doctor (all): "He was to meet someone tonight. Didn't say who. Leave him with me now. Look in at sundown, if you like." | The man at the saloon's door (1.9) and the doctor at sundown (2.8) |
| 1.9 | (the hook) Go to the New Occidental after dark | Nobody | ✗ | **new**, the foreman's man: a well-dressed man steps up on the boardwalk as Harlan comes out of the doctor's (or reaches Main Street, if he left the sheriff): "You're the one brought the sheriff in. A man I work for would like to buy you a drink. The New Occidental, after dark." · if Harlan left him: "You came in by the East Road this morning. A man I work for would like to buy you a drink. The New Occidental, after dark." | He is on the saloon's walk at dusk (2.9) |
| 1.10 | If he left the sheriff: go on into town | Sheriff `shake` (built): "Go on, then. Go on home." | ✓ (town is on the way) | (built) | — |

**The card at the end** (`cards.end`) keeps only what happened ("The doctor takes him in. His horse is put up at the
livery."). Its `next` line ("The rest of the day's your own. Tonight...") goes: the sheriff, the doctor and the man say it now.
**The cue `evening`** (`config/cues.json`) is replaced by 1.8 and 1.9.
**The carry prompt** `.cards`/`carried` "east along the road" is corrected to **west** (a prompt fix, not a line).

**Not said by anyone**, by the canon: the man doesn't say whom he works for (K11), and the doctor doesn't know who the
sheriff was meeting. The man at the table is the man the sheriff was to meet. Nobody says so: a player who sits down
works it out.

---

## Act 2. Day 1's afternoon: the supply run (#1850's errands)

**#1850 writes the errands' own lines** (Sean's seven, 2026-12-11). That session is building them now. This pass adds
only **the direction** at each one: who points to the next place. Its session fits these into its lines and can
change any of them. If the two disagree, #1850's lines win (this issue's trap).

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 2.1 | Go to the store (the list) | The notebook list only | ✗ | **new**, the man (1.9), stepping off: "Hollis's store is open till six, if you came in for goods." | Townsman, passing: "Store's this side, mister. Past the bakery." |
| 2.2 | Buy the list | Grocer (#1850's lines) | — | (#1850) | — |
| 2.3 | Go to the livery (the sheriff's horse) | Nobody | ✗ | **new**, the grocer, as he wraps the goods: "His bay's at the livery, across the street. Somebody'll have to settle his feed." | **new**, the livery man, calling over: "You! Mister! About this horse." |
| 2.4 | Talk to the editor when he stops you | Editor (#1850) | — | (#1850; he comes to you) | — |
| 2.5 | Go to the barber's (bath and shave) | Nobody | ✗ | **new**, the editor, finishing: "You will want a bath before you sit down with anyone, sir. The barber keeps hot water till six." | **new**, the barber from his door: "Bath's hot, mister. Two bits." |
| 2.6 | Pass the afternoon till dark | Nobody | ✗ (SW: 25 real minutes and no word of where to be tonight) | **new**, the barber, as you get up: "Hotel porch is the place to wait out an afternoon. Or the bar, if you're the drinking kind." | The watch (cue at the lamps' hour, 2.9) |
| 2.7 | The drunk's insults | Drunk (#1850) | — | (#1850; no direction needed) | — |

---

## Act 3. Day 1's evening and No Law's night (`no_law_night`)

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 2.8 | (optional) Look in at the doctor's at sundown | Doctor's evening scene (`sheriff_road` `evening`, not built) | ~ "Come back tonight" fights "cards tonight" | Keep the evening scene's lines, and end it **new**: "His wife's with him. There's nothing here for you tonight. Go and meet your man." (was "...Go on. He'll ask for you in the morning.") | — |
| 2.9 | Go into the New Occidental after dark | Notebook `tonight`, a townsman's card line | ⏱ no word at dusk (NC1 and NC2 missed the night and lost days) | **new**, the foreman's man on the saloon's walk from the lamps' hour: "He's inside, at the table by the cards. Go on in." | Townsman (the notebook's line, kept): "Cards tonight at the New Occidental. The corner saloon, door on the corner." · and if the night's missed: the man again next evening, cooler: "He waited on you last night. He's inside again." |
| 3.1 | Sit with the stranger | Stranger `table.sit` (built) | ✓ | (built) | **new**, after 20 s standing: "The chair's for you. I'd take it kindly." |
| 3.2 | Sit still, or act, at the murder | Stranger `table.warn` (built): "you sit still" | ~ (SW: nothing says you *can* act; that's by design: M3) | (built: kept. The choice is the player's, and the hand on his arm says the rest) | — |
| 3.3 | Get Earl up to the doctor's | Barkeep `after.help` (built) | ✓ (SW praised it) | (built) | (built) "Go on! He can't lie there." · then **new**: "Doc's! Past the hotel! Go!" |
| 3.4 | Bang on the doctor's door | Townswoman `carry.street` (new in script) | ✓ | (script's) "Doc's got his lamp lit. Go on." | — |
| 3.5 | Lay him in the front room | Doctor `carry.lay` (built) | ✓ | (built) | — |
| 3.6 | **Go to bed** (the night ends) | Doctor `carry.done` (built): "Nothing more you can do tonight. Go home, get some sleep." | ~ home is 600 m in the dark (SW) | (built), then **new**: "There's beds over the New Occidental, if your place is too far." | **new**, after 60 s still about: "Go to bed, Harlan. I'll send if he wants you." |
| 3.7 | Go to bed, if he didn't carry Earl (Earl dead, Cody down, no Cody) | Nobody but the notebook | ✗ | **new**, barkeep, closing up: "Bar's shut, mister. Go home, or there's a room upstairs." | **new**, barkeep again: "I said we're shut." |

---

## Act 4. Day 2: the morning after, and the sheriff dies (`no_law_day`)

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 4.1 | Stay about town in the morning (wait for word) | Notebook `morning` only | ✗ (but the wait is short: the scene's from 8:30) | **new**, the barkeep, if he slept upstairs, as he comes down: "Doc sent round. You're to stay in town this morning." (Slept at home: nobody; the notebook.) | — (the runner comes) |
| 4.2 | Go to the doctor's | Runner `morning.sent_for` (built): "Harlan! Doc's asking for you." | ✓ | (built) | Townsman (the notebook's, kept): "Doc's been asking for you. His place is past the hotel, on Main Street." |
| 4.3 | Follow the doctor in to the back room | Doctor `this_way` (built) | ~ he went behind a shut door (#1525) | (built) "This way, Harlan. He's in the back." | **new**, from the inner door, after 10 s: "In here. He hasn't long." |
| 4.4 | Hold him down while Doc works (care poor or left) | Doctor `where` (built) | ✓ | (built) | **new**, after 6 s: "Hold him, I said!" |
| 4.5 | Nod or shake at the oath | Sheriff `oath` (built) | ✓ | (built) | (built) a shake or no answer is answered |
| 4.6 | **Come to the funeral tomorrow, ten o'clock** | Nobody (the notebook `sheriff_dead` only; the runner the next day) | ✗ (SW: "Nobody says there is a funeral, or when, or where.") | **new**, the doctor, after `acting`: "We bury him tomorrow. Ten o'clock, up the hill past the church. Be there." | **new**, the widow, as you go: "Tomorrow at ten. He'd want you there." · and the next morning the runner (built cue) |
| 4.7 | Go and sleep (the day's his own) | Nobody | ✗ | **new**, the doctor, after 4.6: "And get some sleep. You look worse than he did." | — |

---

## Act 5. The funeral and the free evening (`funeral`, `evening`)

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 5.1 | Go up to the graveyard at ten | The runner (cue `funeral`, built): "Burying the sheriff at ten!" | ✓ | (built) | (built) `its_time`: "It's time. They're burying him now, up the hill." |
| 5.2 | **Come to the doctor's tomorrow, mid-morning** (No Justice) | Nobody (the notebook `doc_word`: "Doc may have word") | ✗ the slice's biggest gap: nothing sends you to Joe | **new**, the doctor, as the mourners go: "Come by the office tomorrow, middle of the morning. There's a man you should hear out." (Not what it's about: the camp is Joe's to tell, K2.) | **new**, a townsman the next day, from 10:30 (was "Somebody's waiting on you at Doc's."): "Doc's asking after you, Deputy. Says it won't keep." |
| 5.3 | If he missed the funeral: the same | Nobody | ✗ | **new**, a boy sent by the doctor, finding you that evening: "Doc says come by in the morning. There's a man wants to see the deputy." | as 5.2 |
| 5.4 | Sleep (the night) | Notebook `buried` | ✗ (free roam; nobody needs to: the town's evening is the point) | Nothing new: the town's evening has its own life; the notebook says it | — |

---

## Act 6. No Justice (`no_justice_camp`, `no_justice_hideout`, `no_justice_cabin`)

| # | The player must | Who says it now | Mark | PROPOSED: given | PROPOSED: again (stalled) |
|---|---|---|---|---|---|
| 6.1 | Go into the doctor's office | A prompt only ("The doctor's: along Main Street. Go in.", 5 s) | ⏱ | **new**, the doctor at his door as you come up: "In here. He's been waiting since ten." | — |
| 6.2 | Nod or shake: ride with Joe? | Joe `ask` (built) | ✓ | (built) | — |
| 6.3 | Get your horse and ride out | Joe `yes` (built): "Good. Get your horse." | ~ no word of where the horse is | (built), then **new**: "Mine's out front. Yours too." | **new**, after 30 s: "Harlan. We're losing the day." |
| 6.4 | Wait at the camp | Joe `wait` (built): "Wait here." | ~ 1.5 min of nothing (NJ, SW) | **changed**: "Wait here, by the horses. I'll talk to them." (was "Wait here.") | (script's) `camp.long`: "A while yet." **said at 40 s**, not once at the end |
| 6.5 | Follow the trail with Joe | A prompt ("Their trail goes on south-east...") | ✗ | **new**, Joe mounting, after `camp.way`: "Mount up. We follow them." | (script's) `ride.behind`: "Harlan. They won't wait for us." |
| 6.6 | Ride in to Kett's camp: Joe's fury (#1887) | Joe `ride.warn` (built): "When we have him, don't watch." | ~ the stakes are never said | **new**, once each on the ride, before `ride.warn`: "The red shirt. I want him. Not a rope. Not your judge. Him." · "The others are nothing to me. If they stand back, they can stand back." · "Don't tell me to be easy, Harlan. Not today." | — |
| 6.7 | Start it: see "The choice" below | Joe `ride.watch` (built): "How do you want it? Creep in, or shoot from here?" | ~ (H2: shouted "Drop it!" and was dead in 2 s; then what?) | **A (talk first, #1887):** Joe: "You have the badge. Walk in with me. Slow. Let them see it." · a crewman as you come in: "That's far enough, mister." · Joe: "You. In the red shirt. Come out here." · Kett: "Who's asking? ... That's a badge, boys. Easy." (it breaks: one goes for a rifle, or Joe can't hold it) · **B (keep the built choice):** Joe's built line, and after it **new**: "Quiet, then. Down through the cedars. Stay by me." | A: **new**, Joe, if you hang back 15 s: "Beside me. Now." · B: (built) |
| 6.8 | Bind Joe's leg when he's down | Joe `fight.joe_hit` (script): "My leg. Go on. Go on!" | ~ the line says leave him; the game wants first aid | **changed**: "My leg. Tie it off. Quick." (was "My leg. Go on. Go on!") | **new**, after 15 s: "Harlan. My leg." |
| 6.9 | Kick in the shack's door | Joe `joe_door` (built) + the kick prompt | ✓ since #1913 (DK) | **new**, first, as the shooting stops: "He's barred the door. Kick it in." | (built) "There. The door. Put your boot to it." |
| 6.10 | Nod or shake: "Are you going to stop me?" | Joe `ask` (built) | ✓ | (built) | (built) "Is that yes?" |
| 6.11 | Arrest: bind Kett | A prompt only ("He's given up. G: bind him and take him in.") | ✗ (NJ: 7 s of nothing) | (built) Joe `nod`: "Take him. Go on. See what your badge does." · then **new**, Kett: "Well, Deputy? Tie me or don't." | **new**, Kett again: "I'm waiting on you, Deputy. Hands behind me, is it?" |
| 6.12 | Joe, bound up and down (#1876) | A prompt: "Bound up. He can't stand yet." (14 min) | ~ | **new**, Joe: "Give me a minute. I'll stand." | — |
| 6.13 | Take Kett out to the horses (#1876, item 4) | Nobody | ✗ (H2: "Nothing told me where 'take him in' means.") | **new**, Joe: "The horses are below. Put him up on his. We take him to your jail." | **new**, Joe, after 30 s: "Down to the horses, Harlan." |
| 6.14 | Walk Kett to the jail's door | A prompt ("Walk him to the jail's door.") | ✓ (NJ) but a prompt only | **new**, Kett, as you come into town: "Jail's across the street, Deputy, in case you've lost it." | **new**, a townsman: "Jail's yonder, Deputy." |
| 6.15 | Revenge: get the horses | Joe `shake` then `done` (built): "Go outside, Harlan." / "Get the horses." | ✓ | (built) | **new**, after 30 s: "The horses." |
| 6.16 | After any ending: go home and sleep | A prompt ("No Justice is over...") and the notebook | ✗ (NJ, SW: Joe stands mute, nobody speaks) | **new**, Joe, as you part in town: arrest: "He's yours now. I'm going home to my people." · revenge: "Go home and sleep, Harlan. I'll go to mine." · outside or murder: (his built lines say it: he turns off for home) | — |

### The choice at Kett's camp (6.7)

Sean decided on #1887 that the first fight **talks first**, with Joe furious and wanting Kett dead. The built hideout
starts with "Creep in, or shoot from here?". **Option A** builds the stand-off: a short new beat in the hideout,
where Harlan walks in with Joe, Joe calls the red shirt out, and Kett's side breaks it. That is a session's work and
more than these lines. **Option B** keeps today's creep-or-fire choice and adds only Joe's fury on the ride (6.6).
**My pick: A**, since it's Sean's shape, built as its own step after this wiring. Until then, B's line goes in.

---

## The notebook, to agree (`config/notebook.json`; the wiring changes these with the lines)

| Entry | Now | PROPOSED |
|---|---|---|
| `sheriff_in` | "Doc says come back tonight. Till then the day's my own. After dark, cards at the New Occidental..." | Written: "Brought the sheriff in to Doc's, on Main Street. Gut-shot. Bad." Next: "The sheriff asked me to meet a man for him at the New Occidental tonight. The corner saloon. After dark." |
| `sheriff_left` | "After dark, cards at the New Occidental..." | Next: "A man asked me to a drink at the New Occidental, after dark. He didn't say for whom." |
| `tonight` | "The card game's on at the New Occidental... Sit in for a hand." | Next: "The man's waiting at the New Occidental. The table by the cards." |
| `cards_again` | "Missed the card game..." | Written: "Missed the meeting at the New Occidental." Next: "He's there again tonight, they say." |
| `night_over`, `earl_dead`, `earl_at_docs` | "Sleep in a bed (a room upstairs at the New Occidental, or home past the ford)..." | Kept (it says what the doctor and the barkeep say) |
| `sheriff_dead` | "Funeral tomorrow, ten o'clock..." | Kept, with "Doc says" in front: "Doc says the funeral's tomorrow, ten o'clock, at the graveyard up the hill past the church." |
| `buried`, `funeral_missed` | "The day's my own. Sleep tonight, and see what tomorrow brings." | Next: "Doc wants me at his office tomorrow, middle of the morning. A man to hear out." |
| `doc_word` | "Doc may have word..." / townsman "Somebody's waiting on you at Doc's." | Next: "Doc's office, middle of the morning. The man he wants me to hear." Townsman: as 5.2's again. |
| `trail` | "Go with him." | Next: "Go with Joe. He wants the red shirt." |
| `kett_done` | "Home, and sleep." | Kept |

## For the wiring (after Sean's OK)

- Each line goes to its owner: the sheriff's and the doctor's day-1 lines to `config/moments/the_sheriff.json`
  (`SheriffOnRoad`); the far calls (1.2) as a placed voice at the sheriff from the shot; the foreman's man (1.9, 2.9) and
  the barkeep's closing (3.7) to ValleyFolk (a new act man, his hours: from leaving the doctor's, then the saloon's
  walk at the lamps' hour); day 2's to `sheriff_dies.json`; the funeral's to `funeral.json`; No Justice's to its three
  moments and CompanionBrain (Joe's again-lines on stall timers); day 1's errand pointers to #1850's lines.
- "Again" is one timer a beat: the beat's own condition still unmet after N s (the numbers above), said once, then
  the notebook's townsman line (built) if the player wanders far.
- Tests, one a beat: the line is said at its beat, and the again-line is said once the stall time passes without the
  act (and never once the act is done).
- The cue `evening` and the end card's `next` are retired when 1.8 and 1.9 are in.

## Where each line lives (wired, #1874 step 5)

- **Said again on a stall:** `Stalls` (src/moments/stalls.gd), `Act.again` (`again_s.<beat>`, `lines.<beat>_again` in a
  moment's data). Tests: `tests/test_direction.gd` (each beat's again-line once after its stall, never once done; every
  line here in its owner; the sheriff's far calls and "Your hand, man", the foreman's man live), `test_companion.gd` (6.8).
- **Act 1** (1.1-1.8): `config/moments/the_sheriff.json` (`ride_no`, `far`, `lines.far`, `press_again`, `horse_again`,
  `saddle` on the trip card, `picked_up`, `west_again`, `bring_in`, `doctor_done`). 1.8 (the sheriff's ask on the cot) is
  #1850's: the cue `evening`'s `sheriff`, after the end card, which keeps its `next` (#1922 merged first; its flow wins).
  The carry prompt already said west (#1869's fix).
- **The town's word** (2.9, 2.8, 3.6's again, 3.7, 4.1, 5.3): `config/town_direction.json`, `TownDirection`
  (src/people/town_direction.gd, run by ValleyFolk). 1.9, the foreman's man's invite by day, is #1850's (`DayOne`,
  `config/day_one.json` `invite`, `invite_man`); TownDirection puts the same man on the saloon's walk at dusk.
- **Night 1:** `no_law_murder.json` (3.1 `stranger_sit_again`), `no_law_carry.json` (3.3's third word, 3.6's beds).
- **Day 2:** `sheriff_dies.json` (`in_here_again`, `hold_again`, `funeral`, `sleep`, `widow_again`); the funeral:
  `funeral.json` (`doc_tomorrow`, the doctor, to you).
- **No Justice:** `no_justice_camp.json` (6.1 `door`, 6.3, 6.4 `wait` and `long_again`, 6.5 `mount`),
  `no_justice_hideout.json` (6.5's `behind_again`, 6.6 `fury_1..3`, 6.7 B's `creep`), `companion_joe.json` (6.8
  `down_leg`, `leg_again`), `no_justice_cabin.json` (6.9 `joe_barred`, 6.11 `tie_me`, 6.12 `joe_minute`, 6.13
  `joe_horses`, 6.14 `jail_where` and the townsman's `jail_again`, 6.16 `part_arrest`, `part_revenge`).
- **2.1-2.6, the errand pointers:** #1850's own lines say each (the notebook's `invited`, `store_done`, `goods_done`;
  the store's hinge line to Hiram's; the barber's door; Z to pass the time), and #1850's win, so none added.
- **Not wired yet:** 6.7 A, the stand-off
  (#1887); 6.13's again and the walk to the horses (#1876 changes the arrest: Joe's line is said and the ride's card
  follows); 6.15's again ("The horses."): the revenge's ending goes to its ride home by itself, nothing to stall on.
