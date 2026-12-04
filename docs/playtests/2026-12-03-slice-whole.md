# The slice played whole, as a first-time player (#900)

2026-12-04, main at `5a2f440e` (after PR #1518). One Fable session; report only, nothing fixed.

## The short version (read this on the phone)

The writing is the best thing in the slice and it already carries whole scenes: Earl on the way to the
doctor's ("I left my hat." "It was only a dollar."), the doctor at his door ("That's two you've carried to
this door today."), the sheriff's last words, Joe's hat ("He lied about the cards, too."), Kett begging in
the shack, the drunk ("Lead on, Brevet."). The town also answers what you do more than I expected: sit
still at the murder and the whole saloon is saying so by the next evening.

What stops a first-time player is the joins between the acts and a handful of hard faults:

1. **Joe shoots you dead in the hideout fight.** Two fights with Joe along, two times he said "Stop. It is
   me.", then "Then I stop you." about two seconds later, and shot me four or five times, on into my
   unconscious body. I was firing at Kett's men, who were firing at me.
2. **Day 2 stopped at the doctor's inner door.** The runner fetched me, the doctor said "Be quick", the
   screen said "Follow him in", and the door to the sheriff's room was shut with nobody to follow. I got in
   only with a test jump.
3. **People and bodies don't hold between the acts.** The road's sheriff lay in the street all of day 1
   with a doctor standing over him; by day 2 there were two sheriffs and two doctors in one house; the
   first sheriff's body was still on the front-room floor on day 4 when Joe asks for your help; the widow
   was not at her husband's funeral.
4. **The saloon the night after the murder is dead, and at night you can't get out of it.** The barkeep is
   "busy" for good, the card table is frozen at Cody's entrance, and the front door's inner leaf blocks you,
   your prisoner and the drunk you're leading from leaving.
5. **Nobody tells you what's next, or which key.** The funeral is a three-minute window nobody mentions
   (I missed it the first time); the law's key (G) is never shown; about twenty real minutes of nothing
   lie between the doctor's door on day 1 and the card game; lines name Earl two days after he's dead.

The fix list with owners is at the end. Issues opened for each fault are listed there too.

## How it was played, and what that means for the findings

- **Blind:** I read CLAUDE.md, DESIGN.md's index and §12, the roadmap's headings, #953, `tools/playtest.md`
  and the dev bridge's page; no game code. To find how the missions table starts and which key arrests a
  man I read the first lines of `docs/layout/src-missions.md` and the law's paragraph in
  `docs/layout/src-people.md` (a player would have the key list).
- **Without a screen while playing.** The game would not draw in this workspace (no Vulkan surface, the
  OpenGL fallback crashed in its shader compiler on the first frames), so the whole playthrough ran
  `--headless` and I played by what the bridge reports: what's said, the screen's prompts, where people are.
  **I did not see the game during play.** What things look like comes only from the GPU runner's stills
  (below; the films failed). Anything about sight lines, faces, light or animation is not in this report unless a
  still shows it.
- **One long game, plain start, `--world=valley --missions`:** the road, day 1, No Law's night, the carry,
  day 2, the funeral (missed, then attended after a load), the free evening, sleep, load, No Justice to the
  hideout (lost three times). Then short games from the acts' own flags for what I couldn't reach or wanted
  twice: the murder night again (warn Earl, grab Cody), the cabin three times (arrest, shooting Kett,
  revenge), the road again (leave him).
- **Test commands I used, and where:** the clock run fast between acts; `goto` when the bridge's walker
  jammed (often, in town: I can't tell how much of that a keyboard player would feel) and to get into the
  sheriff's room; `ans_cheat` to deal off the bottom; `ans_outlaw` for a man to arrest; `ans_drunk`;
  `cards guests` once; bridge saves.
- **Not played:** the thrown glass, looking the other way, letting a man go, the manners list, No Justice's
  "outside" ending, refusing Joe, the release from the jail (I waited a minute after locking Kett in;
  nothing came).

## The GPU pictures

The game was played headless, so these stills from the GPU runner are the only look I had. They are in
`2026-12-03-slice-whole/`; all 38 are in `requests/render/out/slice-whole-900/` on the branch. What they show that
the play didn't:

- **The saloon at night looks like the game Sean wants.** Lamps, the table, a hand of cards lifted, the gallery
  ([b01](2026-12-03-slice-whole/b01_saloon_night.jpg), [b04](2026-12-03-slice-whole/b04_my_cards.jpg)). The street
  by day too ([a09](2026-12-03-slice-whole/a09_main_street_west.jpg)).
- **Harlan's arms are two grey tubes** when he tends the sheriff
  ([a04](2026-12-03-slice-whole/a04_after_tending.jpg)): the first thing the player sees his own body do.
- **The sheriff lies in the street outside the doctor's** after the card says "The doctor takes him in", a man kneeling
  by him and one on the porch ([a08](2026-12-03-slice-whole/a08_doctors_front_after.jpg)). This is #1526, seen.
- **The places are marked by plain posts**: a red one planted in the road by the sheriff
  ([a02](2026-12-03-slice-whole/a02_sheriff_on_the_road.jpg)), a pale one labelled "Cemetery"
  ([c02](2026-12-03-slice-whole/c02_graveside_from_off.jpg)), a grey slab labelled "Outlaw hideout"
  ([d01](2026-12-03-slice-whole/d01_hideout_after_the_fight.jpg)). A first-time player will ask what they are.
- **The funeral**: the man reading has a torn white strip down his front and holds a black slab; the coffin is dark
  stacked boxes; the mourners stand in one line
  ([c03](2026-12-03-slice-whole/c03_the_service.jpg), [c05](2026-12-03-slice-whole/c05_the_offer.jpg)).
- **Carrying a man fills the screen with him** ([b12](2026-12-03-slice-whole/b12_doctor_answers.jpg)); and that
  shot is still inside the saloon: the scripted walk never got Earl out of the front door at night (#1528).
- Earl down on the boards reads well ([b09](2026-12-03-slice-whole/b09_earl_down.jpg)).

What the pictures don't show, by my own framing: Cody's entrance and the shot (the camera was turned on the door,
b05 to b07; and there is no film of it, see "The GPU job"), the sheriff close on the road (a03), and the cabin (d03 to d09 are the shack's wall: the scripted walk
stuck against it after the door broke; [d04](2026-12-03-slice-whole/d04_kett_gives_up.jpg) has Kett's line and a
broken board, no Kett). Those want a second look by someone with a screen.

## Act by act

### 1. Harlan's homestead at dawn, the road and the sheriff

**Worked.** The opening line on screen ("Dawn. A shot, a while back, from down by the East Road. North,
past the ford.") is enough to set off. The sheriff hails you before you reach him and knows who you are.
Pressing on the wound gets "Christ! That's it. Keep on it." and then the clue about the sorrel horse.
Refusing is answered properly: "You'd leave a man in the road? Then go on. Damn you.", then "Harlan!
HARLAN!" as you walk off, and a card saying a freighter found him.

**Broke.**
- *The sheriff left in the street.* The ride ends with you carrying him at the doctor's; the prompt is
  "E: put him down". Press E there (I had meant it for the horse a moment before) and he drops in the
  street. The card "The doctor takes him in" still comes, the mission ends, and he lies there all day and
  night with the road's doctor stood over him. See act 3 for what that does later. Steps: plain start; run
  to the sheriff; E to lift him by his horse; when the card clears and you stand at the doctor's, press E
  once; walk to the doctor's door.
- *"(Enter: start again)"* is on the end card in the whole slice, and on the "you leave him" card. In a
  continuous game that's an invitation to wipe the morning.

**Confusing or unfair.**
- Getting him to town: the screen never says to bring him to his horse. I carried him to the horse and got
  "Not with a man over your shoulder." from the ride prompt; put him down by it and got "Not now: there's
  something here to see through."; it was lifting him again *while standing by the horse* that did it. A
  first-timer will fumble this for a while with a man bleeding.
- Pressing the wound: I held it six seconds; his bleeding read the same before and after (2.34 ml/s) and
  the game scored my care "poor". Nothing says how long to hold, or that packing is a thing.
- "It's 7 minutes on foot" on the card, and the clock goes on an hour.
- You start with a holster that reads "5 loaded, 24 on the belt" and "you can't hold it: you haven't got
  one".

**Never found.** That shaking your head is an answer worth trying (it is, and it's good).

### 2. The town by day (day 1, about 07:40 to 22:00)

**Worked.** The store's people talk among themselves and it's good ("Seen by whom?"). The storekeeper
offers to serve you.

**Dull.** This is the slice's longest hole. From the doctor's door at 07:40 to the card game at about
22:00 is roughly **25 minutes of real time with no mission, no word of where to be tonight and nothing
that needs you.** Nobody in town mentions the sheriff being shot that morning (the town's news had no
talk of it all day). I ran the clock fast; a player can't.

**The town didn't answer.**
- G at an unarmed townsman shouts "You! Step out here and face me!" (the duel call). He and everyone else
  ignored it, twice.
- The news records the sheriff's shooting as "in the street"; it was a mile out on the East Road.

### 3. No Law's night: the table, the murder, the carry

**Worked.** This is the best act. The stranger's talk at the table lands, and it knew what I'd done that
morning ("They tell me it was you brought the sheriff in. Carried him the best part of four miles."). Each
thing I tried at the murder was answered:
- *Sat still:* "Don't move, friend. Whatever happens next, you sit still." Next day the room has it: "The
  deputy was sat right there when Cody shot Earl. Never lifted a hand."
- *Warned Earl (G):* "Earl! Behind you!" / "Cody? Now hold on, Cody..." / "You keep out of this, mister."
- *Went for Cody (E, twice):* "Get your hands off me! Sit down, or you're next." then "Last time, mister.
  The next one's yours." and the stranger: "Sit down, friend. There's nothing you can do for him."
- After: the barkeep's "Jesus, Cody, my chair!", "Somebody ought to fetch the... hell. Ain't nobody left to
  fetch.", and "He's breathing. Harlan. You. Get him up to Doc's." tell you what to do without a marker.
- The carry and the door are the slice's best two minutes (lines quoted at the top).

**Broke.**
- *Wrong lines in the room.* Three or four people at or near the table say "A man went down by the saloon.
  I never saw what took him." and "There's a man down by the saloon." when Earl is knocked off his chair,
  *before* the shot, inside the saloon, having watched it. Both runs.
- *Wrong fact.* Going for Cody from my chair set `nolaw.seen_from` to "yard". Lines that read it later will
  say I watched from outside.
- *Ambient lines over a dying man.* A minute after the shot, with Earl being carried out: "This town's dead
  as a doornail till payday." and "It's quiet till sundown. Then it's not."
- The barkeep said "The new man sat at the table and watched Cody do it, right here." twice, three seconds
  apart.

**Unfair.**
- The bet timer: about ten seconds, then "Nod to call, shake to fold: 3 s left", then you're folded. I was
  folded in every hand I didn't answer at once. A first-timer is still finding his cards.
- Earl bled at about 20 ml/s and died at the doctor's door on a straight carry with no stops. If he can't
  be saved, fine (the doctor's line covers it); if he can, I don't see how.

**Never found.** Nothing on screen says you *can* do anything at the murder. The stranger tells you to sit
still, and a new player will. The warn, the grab and the glass are there for players who already know.

**Confusing.** The doctor says "Then go home", and your horse is at the homestead (you walked to the
sheriff and led his horse in). Home is a 600 m walk in the dark. Sitting alone at the empty table at 18:30
sells you twenty chips with nobody there to play.

### 4. Day 2: the morning after and the sheriff's last day

**Worked.** The runner is exactly the cue the rest of the slice lacks: "Harlan! Doc's asking for you. Says
the sheriff's sinking." with the way on screen. The deathbed is strong: the wife's "Were you with him?",
"Sorrel... white face. Said friend. He said friend.", the badge, "...pistol... take it.", and the doctor
after: "A sorrel horse and one word. I can't hang a man on that, Harlan." The undertaker next door: "Two in
two days. The sheriff gets the good box; the county's paying for that one."

**Broke.**
- *Stopped at the inner door.* At the doctor's: "He's asking for you. He comes and goes. Be quick.", then
  "Follow him in." The doctor who said it was already in the back room; the door between was shut; E and a
  shove on it did nothing ("something solid: it held"). I waited two minutes; nothing moved. Jumped into
  the back room by a test command and the scene ran at once. Steps: as act 1's fault above (the sheriff
  dropped in the street), sit through the murder, carry Earl in and lay him in the front room, sleep at
  home, ride in, wait for the runner, go to the doctor's. I can't say whether the leftovers cause it or
  whether it's so on a clean run; either way a keyboard player needs a door that opens or a man to follow.
- *Two sheriffs, two doctors.* My knock that morning, before the runner, replayed the night's knock ("Steps
  inside: the doctor's coming." "The doctor takes him in.") and the road's sheriff was moved from the street
  onto the front-room floor beside Earl. So the house held: Earl dead by the door (with "E: take him up"
  catching the E meant for the door, so I picked up the corpse), the road's sheriff out cold beside him,
  and in the back a second sheriff in bed with a second doctor. The first sheriff then "died (gut_wound)"
  on the floor with no word from anyone while the second waited to play his scene. The road's doctor stood
  in the street outside from day 1 to day 4.
- *"Hold E: hold him down while Doc works"* came and went while I stood there; missing it changed nothing I
  could see.

**The town didn't answer.** Holding a townsman at gunpoint in the street outside the hotel: he begged well
("Don't shoot! I got a family!") but then said "...They gone?" to my face with the gun still on him, and
the barkeep and the drifter twenty metres off stayed "calm" throughout. There is no way to arrest him
(right, but nothing says why).

### 5. The night after the murder (day 2's evening)

**Worked.** Walking in gets "You were sat at that table when Cody shot Earl. Never moved. I had it from the
drifter." The barkeep stands you one: "On the house. Just the one, mind." Shoving the drunk is answered by
him ("Do that again and I'll tell the whole street you done it. I'll tell it better than it was."), the
saloon girl and the barkeep ("Not in my place.").

**Broke.**
- *The barkeep is busy for good.* After that first free drink every order for the rest of the night got
  "He's busy" (whiskey, a round; glass in hand or set down; over three minutes). And *the card table is
  frozen* at the moment Cody walked in the night before: the pot still 22, Earl still the dealer, the
  stranger's hand still on it, "stopped by cody", no chair to sit in. Both were fine again after a load, so
  it is the night's state not being cleared at dawn. Steps: play day 1 through the murder and the carry in
  one sitting, sleep, play day 2 to the evening, go to the bar and the table.
- *You can't leave by the front door.* From inside, at night, the door's inner leaf (a glazed door in the
  corner by the entrance) blocks the way out: I stuck against it three times on two nights. The man I had
  arrested, told to follow, stood at the front wall inside for over a minute and was still in the saloon
  the next morning; the drunk I was leading stopped there too. Coming *in* by the same door in the
  afternoon was fine. Shoving it broke the glass (and the pianist cried "That's my window!").
- *The same sentence from six mouths.* "The deputy was sat right there when Cody shot Earl. Never lifted a
  hand. I had it from ..." six times in a minute, and the miner alone reciting four news items in sixteen
  seconds like a ticker. (#1426 knows part of this; it's worse than "heard twice".)

**Never found.** G is the law's verb: arrest a man who's given up, lead a drunk. Nothing on screen says so
until Kett's "Take him in: G by him" on day 4. With a given-up man two metres off, E only shoves the air.

### 6. The funeral (day 3)

**Worked.** The service and the eulogies are right ("He fined me twice, and I'll own I had it coming both
times." "Never once took a drink on the house. I'd pour it and he'd leave the dime."). The Baron's offer
for the widow's place at the graveside, and his turn to you ("the only sweet water for some miles. I have
admired it from the road."), is the best piece of plot in the slice.

**Broke.**
- *The widow isn't there.* The Baron speaks to "ma'am" at the grave; the sheriff's wife was 240 m away in
  the doctor's back room beside the body, where she stayed through day 4. (The GPU still of the offer,
  [c05](2026-12-03-slice-whole/c05_the_offer.jpg), shows five men in a line and no woman.)
- *The mourners pop.* The loudmouth was in the street sixteen metres from me at 09:23; at 10:00 nine
  mourners were at the grave.

**A player would miss it.** Nobody says there is a funeral, or when, or where. It runs 10:00 to 11:30 on
the game clock, which is under three minutes of real time, at a graveyard 200 m behind the church. I was in
the street asking myself what the day was for and missed it; the game marked it seen "from a distance" and
said nothing. I attended only by loading the dawn save and going straight there.

### 7. The free evening (day 3)

**Worked.**
- The bar (after the load): "There you go. Fifteen cents." "On duty, Deputy?" A round: "The new man's
  buying! Step up, gents." / "Obliged to you, mister." Later: "You bought for the house, right here. I ain't
  forgot."
- The room's own talk is a pleasure to overhear: the pianist's stuck C, and the barkeep and the rancher on
  the creek going down ("We lost my brother in it." / "Drowned?" / "He was eight. I was up with the sheep,
  I didn't see it.").
- Cards: a game dealt, I won a hand, "Don't get used to it, mister." The cheat is prompted properly ("Your
  deal. Hold R/X through it to deal yourself one off the bottom"), goes unseen at honest odds, and when
  seen: "Not with him at the table. I seen his deal.", "They won't deal you in", and next morning in the
  street "The deputy cheats at cards."
- The drunk: "Arresting a veteran! On what charge? Drunk? Guilty. Lead on, Brevet." and when I lost him at
  the door, "Lost your prisoner, Brevet. Happens to the best. Never happened to me, mind. I was always the
  prisoner."
- Sleep and load: the save came back with the day, the facts and the town in place.

**Broke.**
- *Earl, two days dead, loses a pot.* After I won a hand off the drifter: "The deputy won a pot off Earl,
  right here. Earl didn't care for it." from the saloon girl and the drunk, several times. Also "The deputy
  took a pot at cards, right here. Cleaned the table out." (it was two chips).
- *"Me caught him at it."* The drifter, next morning: "The deputy cheats at cards. Me caught him at it, by
  the saloon."
- *The wrong words for the law.* Leading the drunk with G puts the duel call on screen: "You! Step out here
  and face me!"
- *The drunk tank never reached* because of the door (act 5).
- A load dropped the man I had arrested (the save's own report lists him as missed).

**Small.** I won with "two pair, eights and fours", the same hand Earl won with on night one.

### 8. No Justice: the doctor's, the camp, the ride

**Worked.** "The doctor's: along Main Street. Go in." is a cue at last. The front-office scene is short and
hard: "You wear the sheriff's badge. Does it do anything?" / "I never yet saw a white man hang on an
Indian's word." / "A jury? They'd stand him a drink." The camp: "They shot the dogs first.", the red shirt,
the hat won at monte, "So today I'm a cowboy." The cowboy's "That's the one sat at Earl's table. Sat right
there." carried my day-1 choice into day 4.

**Broke.**
- *The first sheriff's body is on the floor of the room this scene plays in* (dead since day 2).
- *"Ride there" strands Joe.* At the camp the screen says the trail goes south-east, "follow it with Joe".
  My horse is two steps away and its list offers "the hideout on the mesa". Take it and you arrive alone;
  Joe is a kilometre back, walking at about a metre a second, and the hideout doesn't start. Going back to
  him started it there, 800 m short, with "The hideout's over the brow below you. Go up quiet." Steps: play
  to the end of the camp; E at your horse; pick the hideout.
- Asking the ride list during the camp throws a script error each time (`NoJusticeCamp.ride_refusal`,
  "Nonexistent 'String' constructor", five times in the log).

**Dull.** "Wait here.", then about a minute and a half of Joe standing among the lodges before his next
line. Walked honestly, the trail to the hideout is 1.2 km at Joe's pace: of the order of fifteen to twenty
minutes with, as far as I heard, two lines in it. He does not keep up with a run (110 m behind after 470).

**Odd.** On arriving at the camp the log shows "20+ members broke" (a barrel) with no shot.

### 9. The hideout

**Worked.** The fight has a voice: "Covering!", "Go! I got him!", "Kett! Where you going? Kett, you yellow
son of a bitch!", Joe's "Red shirt's running! The shack!", and at night they lose you ("Where'd he go?").
Men give up when it turns ("Pete's quit on us!", "Enough! We're done. Drop 'em."). Going down wakes you at
the doctor's with a card and a retry on the slope above. That's the right shape.

**Broke.**
- *Joe shoots you.* First fight (night): I hit Pete, who had just put three balls in me; Joe: "Harlan!
  Stop!"; I fired at Boyd; "Then I stop you."; four hits from Joe, the last three after I'd blacked out
  ("It's your heart."). Second fight (day, after the retry): my first shot at Dutch, Joe: "Stop. It is
  me."; two more shots at Dutch, 2.2 s later: "Then I stop you.", five shots from Joe. He had moved up
  between me and them. Both times the card then said "Joe shot you down, and he's long gone." and, under
  it, "Enter: ride back out with Joe and try it again." Steps: reach the hideout with Joe following; open
  fire from 40 to 50 m with him beside or ahead of you; keep firing at whoever is nearest.
- *The retry sets the calendar back to day 1.* After Enter the town's day read 1 again (it was day 4) and
  a save made then is headed day 1 and a fifth the size. The story's facts were kept.
- The same card shows two things that can't both be true (Joe long gone; ride out with Joe).

**Unfair, or at least it will read so.** Three fights, three defeats: twice to Joe, once alone (Joe told
to wait) when I ran out of cartridges. Through the bridge's aim, sights up, at men 22 to 50 m off in the
open, about one shot in seven hit; 29 cartridges is all you carry and five men is the job. I can't judge
the feel through a command line, and combat is known to be open (C3, C4, C8), so take the numbers as a
flag for Sean's own hands. But a new player who dies three times here, twice to his own partner, stops
playing.

**Odd.** Through the whole fight the log carried the saloon's card talk from two kilometres off ("Call.",
"Three aces.") as plain "said" lines. If those are subtitled or heard at the hideout, that's a fault; I
couldn't see.

### 10. The cabin, the jail (from the act's own flag: I never won the fight)

**Worked.** Kicking the bar off the door ("The bar holds. Again." / "The door gives."), Kett's collapse ("I'm
done! I ain't heeled! You're law, ain't you? Then take me in!"), his bargaining, Joe's "Look at me. You
were at my camp." and "Are you going to stop me?" This is the slice's question and it's put well.
- *Stop him:* "Take him. Go on. See what your badge does." / "Bless you, Deputy... I'll come quiet as a
  lamb." / "Take him in: G by him." / the ride card / "Walk him to the jail's door." / "They'll not keep me,
  Deputy. You know that, don't you?" / Joe: "I can gag him." / "You lock Kett in a cell."
- *Let him:* "Go outside, Harlan." Four blows. "Get the horses." "It's over. The bodies are left where they
  lie."

**Broke.**
- *Shooting the man who's given up hangs the scene.* Two balls in Kett's chest from under two metres: Joe
  says "He had his hands up."; Kett says nothing, stays on his feet with his hands up for a hundred seconds,
  then passes out; more than three minutes on he was still alive, no ending recorded, Joe standing mute.
  Before that I shot his hat off his head and he answered three seconds later with "Bless you, Deputy."
  Steps: `--mission=no_justice_cabin`; kick the door in; walk in (that counted as stepping between them);
  shoot Kett twice in the chest; wait.
- The shack's bed offers "E: sleep till morning (saves the game)" at the door all through the standoff. I
  couldn't take it through the bridge; a save from there is worth a test.

**Flat.** The arrest ends on "It's over. Kett's in a cell." Then Joe stands in the street and nobody says a
word: not the doctor (the acting sheriff), not the town, not Kett. After the best question in the slice
the answer is a card.

**Never found without the card.** That the door wants a kick (E held). Nothing says so before the first
kick.

### Under everything: the log

One long game wrote **90,901 script errors**, all but five the same one: "Trying to assign invalid
previously freed instance" at `BarService._collect` (`bar_service.gd:337`), many a second once it starts.
A fresh game has none in its first minute and a half, so something in the play sets it off (the murder
night's end, the bar, or the load: I couldn't tell which from the log). It may be why the barkeep goes
"busy"; whether or not, it buries anything else the log has to say.

## What must be protected

1. The carry and the doctor's door (Earl's lines, "That's two you've carried to this door today.").
2. The murder answering each thing you try, and the town carrying it for days.
3. The deathbed, the badge, and the doctor's "I can't hang a man on that."
4. The graveside, the Baron's offer.
5. Joe at the camp, and "Are you going to stop me?" with both of its answers.
6. The room's own talk in the saloon, and the drunk.

## The five to fix before anyone else plays it

Ranked by what a first-time player would notice.

| # | Fix | Lane | Guess | Issue |
|---|---|---|---|---|
| 1 | Joe never shoots Harlan for firing at Kett's men (a far wider line, a longer warning, never into a man who's down); the down card says one thing | Gameplay | 1 session, Opus medium | #1524 |
| 2 | The sheriff's room on day 2: a door that opens or a doctor who leads, on a run with the first act's leftovers | Gameplay | 1 session, Opus medium | #1525 |
| 3 | The cast holds between acts: one sheriff, one doctor, bodies taken up when a scene ends, the widow at the grave (#1069 is this work; give it these cases) | Gameplay | 1-2 sessions, Opus medium | #1526 (with #1069) |
| 4 | The saloon after the murder: the bar and the table cleared at dawn; the front door lets people out at night | Gameplay | 1 session, Opus medium | #1527, #1528 |
| 5 | Say what's next and which key: a runner or a bell for the funeral, a line sending you to the saloon on day 1, G shown for the law the first time it can be used, "kick it" at the shack, the horse for the sheriff; and the wrong lines (Earl after his death, "Me caught him", "a man went down by the saloon") | Gameplay (lines: the writing step) | 1 session, Sonnet medium for the cues; the lines with #1426 | #1529 (lines); the cues have no issue: they are this row |

Next after those: shooting Kett hangs the cabin (#1531); the retry resets the day and "Ride there" to the
hideout strands Joe (#1530); the `BarService` error (#1532); the day-1 afternoon with nothing in it; the
arrest ending's silence.

## The GPU job

Two jobs, **$0.18 in all** (the limit was $5). **No films: the runner's film path wrote no frames, twice.**

- `slice-whole-900` (run 61): 38 stills at 1280x720 on an RTX 3090, 36 pod minutes, **$0.13**. Marked failed because
  its four films weren't made.
- `slice-night-film-900`: one short film of the murder night, sent by `tools/gpu_render.py film` as the tool writes
  it (`--movie=$OUT/frames/f.png`), 13 pod minutes on an RTX 2000 Ada, **$0.05**. The game ran its 104 seconds and
  no frame was written.

Both logs say the same thing on every frame: `f_wav.is_null()` in Godot's movie writer
(`movie_writer_pngwav.cpp:145`), which is what it says when it can't open its sound file, most likely because the
frames folder isn't there on the pod when the game starts. I stopped at two tries. Whoever next wants a film from the
runner with `--game-args` should check that first (a tool fault, not the slice's; no issue opened).

The month's pods stood at $4.96 of the $9 cap before the first job.
