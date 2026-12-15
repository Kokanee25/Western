# Day 1: the supply run, the lines (PROPOSED, #1850)

Status: **PROPOSED**, for Sean's Script OK (#1150). The words live in `config/day_one.json` (the talks), `config/cues.json`
(the sheriff on the cot, the doctor), `docs/scripts/town.json` scene `day_one` (the drunk, the street, the paper) and
`config/notebook.json` (Harlan's notebook, its table in `notebook.md`). Change them there; this page is for reading.
Harlan never speaks: a question is answered by a nod or a shake (or nothing).

## The order of the day

1. **Doc's, about noon.** The sheriff on the cot, Harlan by him: *"The New Occidental... tonight. A man's waiting on me. Go in my place. Tell him I'm... held up."* The doctor: *"He was to meet someone tonight, at the New Occidental. Didn't say who. There's nothing more you can do here till dark: see to your own business, and come by after."*
2. **Out in the street:** the foreman's man comes up (below). The notebook: somebody to meet tonight; the shopping list.
3. **The store** (west end), **the livery** across the street (the horse, the sorrel, the hinge), **the editor** stopping him on the way, **the drunk** wherever he meets him, **the street** staring.
4. **The barber's** next to Doc's: a bath and a shave, an hour, the town's talk through the partition.
5. **Till dark:** sit in any chair (the store's bench chairs, the New Occidental's) (Z lets the time pass to half past seven), then the New Occidental.

## approach: invite (invite_man)

- "You're the one brought the sheriff in."
  - walked past him (#1970): "You were on the East Road this morning, they say."
- "A man I work for would like to buy you a drink. The New Occidental, after dark. He'll find you."
- "Good afternoon to you."

## approach: editor (editor)

- "Mister! A moment. Bérubé, the Clarion. You're the man who brought the sheriff in."
  - walked past him (#1970): "Mister! A moment. Bérubé, the Clarion. You were on the East Road this morning, they tell me, before the freighter found him."
- "They're saying on the East Road. Was it?" (walked past him: "Is that where he was lying? The East Road?")
  - nod: "The East Road. Good. I had it from the barber, which is to say I didn't have it."
  - shake: "No? Then half this street is lying to me, which is about the usual half."
  - none: "Not a talker. Well, I've printed silence before."
- "Did he say who did it?" (walked past him: "Was he talking, when you came on him? Did he say who did it?")
  - nod: "He did? Mon Dieu. Then that goes on the front, and you'd best mind your back."
  - shake: "No. No, they never do, when it matters."
- "It'll be in the morning's paper. I'll get it right; I always get it right. Good day, mister."

## talk: store (storekeeper)

- "Ah. The monthly visit. Coffee, flour, lamp oil, and not a word more than you have to."
- "And a box of .45s. On the book, as ever. You're one of the few who pays it down."
- "Heard you brought the sheriff in. Is it as bad as they're saying?"
  - walked past him (#1970): "A freighter brought the sheriff in, they say, and you were on that road. Is it as bad as they're saying?"
  - nod: "God help him. And the county'll send us some fool from down the line."
  - shake: "Well. That's something. Doc's good with a knife, whatever else he is."
  - none: "Not a word more than you have to. I did say."
- "Hinges I don't keep. Hiram at the livery pulls them off his old stalls, across the street. He'll sell you one for a dime and an hour's complaint."
- "It'll be sacked by the door for when you start home."

## talk: livery (liveryman)

- "That's the sheriff's horse in the end stall. Somebody led him in off the East Road, saddle and all."
- "Who pays his feed now? The county don't know where Salt Creek is. You?"
  - nod: "Fifty cents the week, and he eats like a congressman. Obliged."
  - shake: "Then it's me, till somebody remembers him."
  - none: "Then it's me, till somebody remembers him."
  - can't pay: "Bring it when you have it. He'll eat either way."
- "Funny thing. Only rider in off the East Road this morning, ahead of you, was a man on a bald-faced sorrel. Going like the devil was behind him. Never stopped here."
- "A hinge? For a barn door? There's a strap hinge off the old box stall. A dime, and you never had it from me."

## door: barber (The barber, through the door)

- "It's on the latch. A bath's a quarter, a shave's a dime: thirty-five for both, and the water's hot."
  - nod: "Come in, then. Mind the step."
  - shake: "Another time, then."
  - none: "Another time, then."
  - can't pay: "Thirty-five cents, mister. Come back when you have it."
- The bath, through the partition:
  - The other tub: "Gut-shot on the East Road, and him the law. What's the county pay a sheriff? Forty a month?"
  - The barber, stropping: "Not enough."
  - The other tub: "Water. Out here it's always water. You mark me."
  - The barber: "I'll mark you, Mr. Peck, if you don't hold still."
  - after: Shaved close and scrubbed. The barber never asked you a thing.

## The town (docs/scripts/town.json, scene `day_one`)

- `drunk.hermit` (The first time he lays eyes on Harlan (day 1, before the badge): always his first):
  - "The hermit's come down off his hill. Lock up your daughters and your conversation."
- `drunk.army` (Another meeting on day 1, before the badge):
  - "Look at him stand. That's Army, that is: back like a ramrod and a face like a court-martial. What were you, son? Don't tell me. Commissary. You've the look of a man who counted beans and found one short."
  - "I know that walk. Army walks like it's owed money. You were a sergeant, or I'm a Methodist."
- `drunk.lamp_oil` (Another meeting on day 1, before the badge):
  - "Once a month he comes down for coffee and lamp oil. Lamp oil! What's a man alone up there want with light? Reading his letters from nobody."
  - "Comes to town once a month, buys his flour, speaks to no one, goes home. A confirmed bachelor of the old school, gentlemen. Very old school."
- `drunk.carried` (Day 1, the sheriff brought in alive, before the badge):
  - "Carried the sheriff in, they say. First thing in a month you've brought to town that wasn't flour. Don't let it go to your head; there's nothing up there to stop it."
- `stare.him` (Harlan passes on day 1, the sheriff brought in):
  - "That's him. The one brought the sheriff in."
  - "Him, there. Carried the sheriff clear into Doc's, I heard."
  - "That's the fella. Found the sheriff on the East Road."
- `stare.wrong_name` (Harlan passes on day 1, the sheriff brought in: a man trying to place him):
  - "Afternoon, Mr. Haskins. It is Haskins? From up the creek."
  - "Hollister, ain't it? Your place is up past the ford."
  - "You're the Swede's brother. No? Well, you've the look."
- `stare.left` (Harlan passes on day 1, having left the sheriff in the road):
  - "That's the one walked on past him, they say. Left him lying in the road."
  - "Him. Freighter found the sheriff after he'd gone by."
- `paper.told` (The morning after: the Clarion has what Harlan nodded to):
  - "You're in the Clarion. 'A homesteader of this valley, who would give his name to no one.' That's you to the life."
- `paper.named` (The morning after: the Clarion says the sheriff named his man to Harlan (he nodded to it)):
  - "Paper says the sheriff named the man that shot him. To you. Half the town wants to know who, and the other half's afraid you'll say."
- `paper.nothing` (The morning after: Harlan told the editor nothing):
  - "Clarion says the man who brought the sheriff in wouldn't say a word. Bérubé's sore as a boil about it."
- `paper.nothing_left` (#1970: walked past the sheriff, told the editor nothing):
  - "Clarion says the man who rode past the sheriff wouldn't say a word to the paper either. Bérubé's sore as a boil about it."

Wrong names (Haskins, Hollister, the Swede's brother) are on purpose: nobody in town knows his name (R11: never said right).
The paper: Sean made the Clarion daily (2026-12-11); people.json's card still says weekly, Thursday.
