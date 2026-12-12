# Playtest: the opening, the critic (second run), 2026-12-11

Played blind on the GPU pod (`opening2`, RTX A4000), from "You've started a new game. Play it."
First turn 03:27 UTC; ended 03:52 (about 25 minutes of play, 42 turns plus the end, 4 restarts).
Each restart took about 2 minutes of real time. Game times below are the game's clock (`t`, in seconds).
Screenshots in [2026-12-11-c2/](2026-12-11-c2/).

## What I did

**First play (from `opening`)**
- t 0: Loading, then a ranch yard at dawn and a subtitle: "Dawn. A shot, a while back, from down by the East Road.
  North, past the ford." ([01](2026-12-11-c2/01-dawn-card.jpg)). No compass, no map. I worked out north from the sun
  (dawn, so east is the sun) and took the wheel track away from the ranch.
- t 30-60: ran north about 45 s. Passed a white post with a floating label "ford: Salt Creek at a gravel ford"
  ([02](2026-12-11-c2/02-ford-marker.jpg)). I never saw water or a creek; the "ford" was dry ground.
- t 75-96: saw a tall red post with a horse beside it and ran to it. I ran *past* the man without seeing him: the
  Sheriff's "Hold it! Who's that?" was up 2.1 s while I was running, and the nod/shake prompt came up with nobody in
  view ([03](2026-12-11-c2/03-prompt-no-man.jpg)). Turning back I found the red post labelled
  "Where Harlan finds the sheriff (the opening)" ([04](2026-12-11-c2/04-dev-marker.jpg)) and the man lying at its foot.
- t 104-128: walked to him. Prompt changed to "Hold E on his wound to press it. E by his horse to take him in, or tap E
  by him to carry him to the doctor's". I held E. While I pressed, the camera showed only the ground and my hand
  ([05](2026-12-11-c2/05-clue-line-ground.jpg)); the clue line "Stranger on a bald-faced sorrel. Rode up easy. Called
  me friend and shot me." was up 1.1 s. Then "Christ! That's it. Keep on it." and "Packed and bound. E by his horse to
  take him in".
- t 130-150: "E: take him up", tapped E, "Get him to his horse: E by it puts him across the saddle.", walked to the
  horse, E. Card: "You get him up across his saddle and lead his horse down the East Road into town. It's 7 minutes on
  foot." ([06](2026-12-11-c2/06-travel-card.jpg)).
- t 155-170: in town at a white house with a porch. The sheriff lay in the street; no doctor in sight
  ([07](2026-12-11-c2/07-doctors-no-doctor.jpg)). Four lines went past in about 11 s, out of order (see below).
  Later a man stood on a porch further along. Prompt: "Help Doc get him inside: E to take him up."
- t 174-184: E, walked at the door. I hit the wall beside it ([08](2026-12-11-c2/08-wall-not-door.jpg)); "E: bang on
  the door" flashed 1.5 s and then the end card: "The doctor takes him in. His horse is put up at the livery. (Enter:
  start again)" ([09](2026-12-11-c2/09-end-card.jpg)), then "The day's your own. Come evening, there's a card game at
  the Salt Creek, on the corner of Main Street."
- t 190-228: I could still walk, so I went into the doctor's house: hall, dispensary with shelves of bottles, an
  office with a desk ("E: sit down") and a front room with a chair. Nobody inside. Inside I kept walking into walls
  ([10](2026-12-11-c2/10-inside-walls.jpg)).

**The other choices (restarts)** are under "The choices".

## The choices

| Beat | Choice | Start | What it did |
|---|---|---|---|
| At the man | kneel and hold E on his wound | `opening` (first play) | "Christ! That's it. Keep on it." then "Packed and bound". Horse, travel card, doctor's, end card. Doctor: "Somebody packed that wound, and packed it right. That's bought him some hours." |
| At the man | nod (help him) | `found` | Nothing of its own: the same "Hold E on his wound... E by his horse... or tap E by him..." prompt and the clue line. Nodding didn't feel like it did anything. |
| At the man | shake (leave him) | `found` | Sheriff: "You'd leave a man in the road? Then go on. Damn you." ([12](2026-12-11-c2/12-shake-line.jpg)). Walking away about 10 s brought a card: "You leave him on the road. Later that morning a freighter coming down the East Road finds him and hauls him into town in the back of his wagon." ([13](2026-12-11-c2/13-leave-card.jpg)), then "The day's your own...". |
| At the man, unpacked | tap E: carry him to the doctor's | `found` (after nodding) | He goes on my shoulder, but the prompt says only "Get him to his horse: E by it puts him across the saddle." Nothing told me where the doctor's was. I carried him about 25 s; no line, no change, he never spoke, the carry was slow even with run held. His body covered half the screen ([11](2026-12-11-c2/11-carry-blocks-view.jpg)). I gave up. |
| Packed | tap E: carry him to the doctor's | `packed` | The same as above: "Get him to his horse". White bandage strips and red streaks hung in the air ([19](2026-12-11-c2/19-floating-bandage.jpg)). Not carried further (out of time). |
| Packed | E by his horse | `opening` (first play) | The travel card and the doctor's (as above). |
| At the doctor's | E to take him up and get him inside | `door` | This time the doctor stood in the doorway ([15](2026-12-11-c2/15-doctor-face.jpg)). Walking up to him gave the end card at once, plus "Time running x1.0 at 07:24 (T: faster)" ([16](2026-12-11-c2/16-time-running.jpg)). E on the doctor afterwards did nothing; he stayed in the doorway. |

Ran out of time for: carrying him on foot all the way to town (7 minutes, both packed and unpacked); "E: bang on the
door" on purpose; the evening card game; the livery.

## What I looked for

- **"The doctor takes him in."** (`opening`, first play). I went inside: hall, dispensary, office, front room. No
  sheriff, no doctor, no bed with a man in it. I didn't find a back room or upstairs (I kept walking into walls). In
  the `door` run the doctor was still standing in his doorway after the card, and the sheriff was gone from the street
  ([17](2026-12-11-c2/17-street-empty.jpg)): he vanished, nobody carried him.
- **"His horse is put up at the livery."** I didn't know where the livery was and didn't look (out of time).
- **"A freighter... finds him and hauls him into town."** I went back to the red post: the sheriff was gone, his
  horse was still standing in the field ([14](2026-12-11-c2/14-road-empty.jpg)). No wagon, no freighter, no tracks.
  It happened off screen in a second, though the card says "later that morning".
- **"Somebody packed that wound."** I never saw the wound or the packing: the camera looked at bare ground the whole time.

## What do I do now?

- After the dawn line: "Go north past the ford." I knew the goal but not the direction: I had to read the sun. About
  20 s of looking around.
- At the ford marker: "Keep north." Yes, but the "ford" had no water, so I wasn't sure I'd crossed anything.
- When the nod/shake prompt came up: "Help *who*?" I didn't know for about 15 s: there was nobody on screen.
- At the man: "Press the wound, or horse, or carry." Clear enough, though three choices in one long line.
- After "Packed and bound": "Go to the horse." Clear.
- In town, after the lines: "I don't know." The doctor had already said "Come back tonight", so I thought the scene
  was over, then "Help Doc get him inside" came up. Unsure for about 10 s; where was Doc?
- After the end card: "The day's your own; card game in the evening." Clear, but with "(Enter: start again)" on the
  card I wasn't sure if the game had ended or not until I tried walking.
- After "tap E to carry him to the doctor's": "Which way is the doctor's?" I never found out.
- After shaking my head: "Walk away?" I guessed; the card came after about 10 s of walking.

## What I couldn't read

Nearly every line was flagged `short` by `read screen`:
- The Sheriff's clue, "Stranger on a bald-faced sorrel. Rode up easy. Called me friend and shot me.": up **1.1 s**
  (first play), 0.4 s (`packed`), 3.1 s (`found`). This is the mission's key clue and it's nearly unreadable.
- "Hold it! Who's that?": 2.1 s, while I was running past him.
- The nod/shake prompt: 8.0 s on the first play, but **0.1-0.2 s** after each `found` restart.
- "Closer: kneel by his wound": 0.3 s and 1.5 s.
- "Packed and bound. E by his horse to take him in": 4.0 s. "E: take him up": 1.3 s.
- The travel card (two lines): 5.0 s.
- At the doctor's: Townsman "I'll get Doc! Don't move him." **0.2 s**; Doctor "Shot in the belly..." 2.4 s; Townsman
  "Doc! A man's took bad at Doc's..." 3.6 s; Doctor "Somebody packed that wound..." 4.5 s. In the `door` run, "Somebody
  fetch Doc!" (credited to the Doctor) was up **0.0 s**.
- "E: bang on the door": 1.5 s, and then the end card replaced it.
- The leave card (three lines): 6.0 s, flagged short.

## What people did wrong

- At the doctor's (first play) the doctor spoke ("Shot in the belly. Help me get him up the steps.") before he was
  anywhere I could see. The townsman then shouted "Doc!" *after* the doctor had already spoken twice, and said "A
  man's took bad at Doc's", while standing at Doc's.
- A line credited to the **Doctor** says "Somebody fetch Doc!" (`door` run).
- The doctor said "Come back tonight" before he'd asked for help getting him inside, and before he was inside.
- After "The doctor takes him in", the doctor stayed standing in his doorway, and E on him did nothing. The sheriff
  just disappeared from the street.
- The sheriff said nothing while I carried him on foot, unpacked, for 25 s.
- After I left him, the sheriff vanished from the road within seconds; his horse stayed.

## What broke

- Dev markers in the world: a tall red post with "Where Harlan finds the sheriff (the opening)" floating above it
  ([04](2026-12-11-c2/04-dev-marker.jpg)), and a white post "ford: Salt Creek at a gravel ford"
  ([02](2026-12-11-c2/02-ford-marker.jpg)). They give the story away and look like a debug build.
- "Tap E by him to carry him to the doctor's" doesn't lead to the doctor's: the prompt that follows sends you to the
  horse.
- Floating white bandage strips and red streaks in mid-air after taking him up from `packed`
  ([19](2026-12-11-c2/19-floating-bandage.jpg)).
- My own legs look like smooth grey cylinders when I look down ([18](2026-12-11-c2/18-grey-legs.jpg)).
- In town, blank white/grey boxes stand where buildings should be ([20](2026-12-11-c2/20-grey-boxes.jpg),
  [17](2026-12-11-c2/17-street-empty.jpg)).
- The sheriff's head looked like a pale grey blob from a distance (first sight of him at the post).
- "Time running x1.0 at 07:24 (T: faster)" appeared over the end card: a dev line.
- The end card says "(Enter: start again)", but the game carries on in free roam behind it.

## What was flat or confusing

- No way to tell north from the screen except the sun. "North, past the ford" with a dry ford.
- You can run right past the man: he's flat in the brush, the camera is level, and his first line goes while you're
  running. The nod/shake prompt comes up with nobody on screen.
- Pressing the wound shows only dirt: no wound, no hands on him, no face. The most important moment of the act has
  nothing to look at.
- Nodding to help does nothing that walking up doesn't do already.
- The arrival in town is a rush of out-of-order lines in about 11 s, then a prompt, then it ends the moment you walk
  near the door. "Help Doc get him inside" never happens on screen: there's no carrying up the steps, no bed.
- Carrying him blocks half the view, and is slow.
- Doors are hard to walk through (I hit the wall beside the doctor's door twice, and the frames inside).

## What was fun

- The opening picture: dawn over the ranch, long shadows, the mountains. It made me want to go.
- Finding the man by the road with his horse standing by: a good image once I'd turned round.
- The shake line, "You'd leave a man in the road? Then go on. Damn you.", landed: it made leaving feel bad.
- The doctor's line "Somebody packed that wound, and packed it right. That's bought him some hours." is a nice reward
  for pressing the wound.
- The doctor's face is good and believable close up ([15](2026-12-11-c2/15-doctor-face.jpg)). The doctor's house
  inside (dispensary shelves, office desk) is well dressed.
- The leave card's freighter is a good, grim touch.

## The top three things to fix

1. **Lines are gone before they can be read.** The sheriff's clue (the shooter on a bald-faced sorrel) was up 1.1 s;
   the town lines 0.0-4.5 s and out of order. Lines should stay up until read and not cover each other.
2. **The arrival at the doctor's doesn't make sense.** The doctor speaks before he's there, a Doctor line asks for
   Doc, "come back tonight" comes before "help me get him inside", then the act ends on walking near the door and the
   sheriff vanishes from the street. Nothing that the card says (the doctor takes him in) can be found inside.
3. **Debug things on screen and broken choices.** The red "Where Harlan finds the sheriff" post and the "ford" label
   post, the "Time running" line, floating bandages, grey legs and grey box buildings. And "tap E to carry him to the
   doctor's" only sends you to the horse.

---

## The score against Sean's night (the session that ran it, #1860 step 2)

**How it ran.** As step 1's (`tools/pod_play.py`, the drawn valley, a new game), now under step 2's brief: every
choice a beat offers, find what the story says, 30 minutes. A fresh agent that read only the critic section of
`tools/playtest.md`; never `events`, the code, the issues or step 1's report. 42 turns and 4 `@restart`s (`found`
twice, `packed`, `door`), each ~2 min of real time; no crash. Pod: RTX A4000 at $0.17/h, 33 pod-minutes (its own
count 27.9 min of play), **about $0.09**, terminated and checked gone. The critic: ~156k tokens, 26 min.

| Sean's complaint (the opening) | Score | What the critic said |
|---|---|---|
| The sheriff 350 m off with no sign | **caught** | "No way to tell north except the sun"; "you can run right past the man"; found him by the debug post |
| Standing on top of him to press | **caught, in other words** | "Pressing the wound shows only dirt: no wound, no hands on him, no face" (it doesn't name where you stand) |
| No lines while pressing | **caught, in other words** | The press's only lines go too soon: the sheriff's clue up 1.1 s (0.4 s from `packed`) while the camera looks at dirt |
| Cards too quick to read | **caught** | The clue 1.1 s, "Somebody fetch Doc!" 0.0 s, four lines in 11 s out of order, the nod prompt 0.1-0.2 s |
| The doctor walks to an empty spot, stands on his step | **half**: the step caught, the empty spot not played | "The doctor stayed standing in his doorway, E on him did nothing", the sheriff vanished. The empty spot comes when you carry him on your shoulder to the door: the carry was started from `found` and `packed` but never walked to town (7 min on foot) |
| Enter restarts the game | **caught** | "(Enter: start again)" on the end card, "but the game carries on in free roam behind it" |
| The sheriff stiff on the cot | **missed** | It went in and looked, and said plainly "no sheriff, no doctor, no bed with a man in it"; the cot comes after the carry's hand-in, the branch it ran out of time for. Not shown unreachable, so not counted |

**5 of 7 caught (2 in other words), 1 half, 1 missed: not a pass** (step 1: 3, 1, 3). Playing every choice fixed both
of step 1's branch misses (the press). The two left are both at the end of one branch: carrying him on your shoulder
all the way to the doctor's door, which is 7 minutes on foot and doesn't fit 30 minutes beside every other choice. A
start with him on your shoulder by the doctor's door (`carried`) would put it inside the budget.
