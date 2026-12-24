# Where nobody spoke (#2233)

What people in town saw, and whether anyone said a word about it within a few seconds. Counted by the game itself:
`TownMoments` writes each moment down, and the dev bridge's `lr_silences table` prints this (`lr_silences all`: every
moment, with who saw it, where and at what hour). Every line here is PROPOSED, in `docs/scripts/town.json`, scene `silence`.

**How it was played.** Headless, `--world=valley --try=fps --try=brawl --no-murder`, badge on. Three scripts: payday
(Sat 24 June: knocks from half past six, a gun out and put up in the saloon, the loudmouth hit till he dropped, the
street and the doors near midnight, Sunday morning); an ordinary night (Mon 26 June, the same with a drink bought and the
miner hit); payday again, a shot let off in the saloon. "Before" is with these lines switched off (`lr_silences off`),
"after" the same three with every line of #2233 in. No two nights run alike, so the rows' counts differ: read
the share that met a line, not the number.

| What people saw | Before: seen | met a line | After: seen | met a line |
| --- | ---: | ---: | ---: | ---: |
| A knock at a shut door, somebody in | 12 | 0 | 12 | 12 |
| The doctor: leaves | 4 | 1 | 1 | 1 |
| The doctor: tends | 3 | 0 | - | - |
| Your gun still out twenty seconds on | 3 | 1 | 3 | 2 |
| A man out cold comes round | 2 | 0 | - | - |
| A minute on the street with people by | 1 | 0 | 3 | 1 |
| You standing by with the badge on | 3 | 2 | - | - |
| A beaten man walks off to the doctor | 1 | 0 | - | - |
| The doctor: done | 1 | 0 | - | - |
| A theft | 1 | 1 | 1 | 0 |
| You in at the saloon's door | 4 | 4 | 4 | 4 |
| A quarrel started | 8 | 8 | 5 | 5 |
| You asked to step in | 4 | 4 | - | - |
| Your gun drawn | 3 | 3 | 3 | 3 |
| A quarrel over | 8 | 8 | 5 | 5 |
| Your gun put up | 2 | 2 | 2 | 2 |
| A man struck | 7 | 7 | 3 | 3 |
| A man laid out | 2 | 2 | - | - |
| The doctor: runs | 4 | 4 | 1 | 1 |
| A man shoved | 7 | 7 | 1 | 1 |
| The doctor: told doctor | 1 | 1 | - | - |
| A drink bought | 1 | 1 | 1 | 1 |
| You by a man in the street | 1 | 1 | 3 | 2 |
| Your gun fired | 1 | 1 | 1 | 1 |
| You put out of the saloon | - | - | 1 | 1 |
| **All** | 84 | 58 | 50 | 45 |

The after was played on main as it stood that night, with #2230 in: the barkeep warns you, throws you out and runs for the
doctor himself, so there was less fighting to see. No man was laid out in it. An earlier after, before #2230 came in, met 70 of
75, and there a man coming round had his line both times. The five left silent: two minutes in the street, a man passed
there, a theft nobody cried, and a gun still out after it had been fired.

Cards, in a fourth night with the lines off: sitting down, a cheat called, being turned away and getting up each had their
line already, six of six. Not met in any of these nights, so not measured: an arrest, a man jailed or let go, a death.

## The lines, by what was seen

### A knock at a shut door
Nobody answered one of twelve. Now someone the book has in there comes to it and speaks through it; the door stays barred.
The keeper first, a man in his bed last, nobody once you've stepped away.

- **storekeeper** (`silence.knock.store`): "We're shut. Seven in the morning, and I'll be glad of you." / "Counter's closed. It'll all be here at seven, and so will I."
- **storekeeper** (`silence.knock.store.late`): "The bar's across, and it stays across till seven." / "Who's that? ... No. Whatever it is, it'll keep till seven."
- **store wife** (`silence.knock.store_wife`): "The store shuts at six. I'll thank you to come back when it is open."
- **store wife** (`silence.knock.store_wife.late`): "It is past ten o'clock. I'll thank you to take your hand off my door."
- **landlady** (`silence.knock.hotel.supper`): "We're at table. Supper's at six, and you'd want to have been asked."
- **landlady** (`silence.knock.hotel`): "Supper's done and the door's to. I guess you can say it through the wood." / "Door's shut once supper's done. If it's a room you're wanting, I let those by daylight."
- **landlady** (`silence.knock.hotel.late`): "There's people asleep in here who pay to be. Go home."
- **bank clerk** (`silence.knock.hotel.clerk`): "I beg your pardon. Mrs. Rudd has the key, and I'm in my stocking feet."
- **peck** (`silence.knock.hotel.peck`): "Who is it? ... I can't open to you. I'm only a lodger here."
- **smith** (`silence.knock.smithy`): "Fire's out."
- **smith** (`silence.knock.smithy.late`): "Is it a horse? ... Then it'll keep."
- **undertaker** (`silence.knock.undertaker`): "Is anybody gone? ... Then it will keep till morning." / "If you're standing up to knock, you can wait till I open."
- **swede** (`silence.knock.undertaker.swede`): "Is late. The shovel, she is put away, ja?"
- **hardware** (`silence.knock.hardware`): "We're shut. What did you want it to do? ... It'll do it just as well tomorrow."
- **hardware** (`silence.knock.hardware.late`): "I sleep on top of the powder, friend. Knock softer."
- **doctor** (`silence.knock.doctor`): "Are you bleeding? Is anyone? Then come to me in the morning." / "If you can knock like that there is nothing the matter with you."
- **doctor** (`silence.knock.doctor.late`): "Is anyone hurt? ... Then I can do nothing for you but go back to bed."
- **liveryman** (`silence.knock.livery.late`): "Two bits a night buys the horse a bed. It don't buy you me at this hour."
- **town drunk** (`silence.knock.livery.sarge`): "Halt! Who goes there? ... Wrong. Go back and do it again, Brevet."
- **wagonwright** (`silence.knock.wagonwright`): "Well. ... The tools are down, and a wheel wants daylight."
- **joiner** (`silence.knock.carpenter`): "I've put the plane down. Two feet or twenty, it's tomorrow."

### A man on the floor
Only when nobody's said a thing about it for a few seconds. The jokes aren't said over a man who's bleeding. What the
doctor says at his side is #2230's; here he only sets out.

- **miner** (`silence.laid_out.miner`): "He's breathing, my son. I seen his waistcoat go."
- **drifter** (`silence.still_down.drifter.pueblo`): "Saw a man go down like that in Pueblo. He got up on the Tuesday."
- **rancher** (`silence.laid_out.rancher`): "Turn him on his side, please. He must not choke."
- **hardware** (`silence.laid_out.hardware`): "What did you want it to do? ... Well. It did it."
- **fiddler** (`silence.laid_out.fiddler`): "I allow that's the one he didn't see."
- **saloon girl** (`silence.laid_out.girl`): "That's the first he's been quiet since sundown."
- **pianist** (`silence.still_down.pianist`): "Ach, payday. In Leadville they did this in the street."
- **undertaker** (`silence.still_down.undertaker.colour`): "No, he's not mine. Look at his colour."
- **store wife** (`silence.still_down.store_wife`): "I'll thank somebody to put a coat under that man's head."
- **section hand** (`silence.still_down.section_hand`): "Had a mule go down like that. She got up."
- **shift boss** (`silence.still_down.shift_boss`): "Out. I've seen three this year. Two got up."
- **wagonwright** (`silence.still_down.wagonwright`): "Well. ... He's sprung, not broke."
- **swede** (`silence.still_down.swede`): "This one, he is too warm for me, ja?"
- **bank clerk** (`silence.still_down.clerk`): "I beg your pardon, but ought he to be lying like that?"
- **barkeep** (`silence.still_down.barkeep`): "He's lying where four men could stand. That's twenty cents a round." / "Jesus. Is he taking a room?"
- **townsman** (`silence.still_down.townsman`): "He's not moved. I've been watching his hand."
- **miner** (`silence.still_down.miner`): "Still abed, is he? 'Tis a hard floor for it."
- **drifter** (`silence.still_down.drifter`): "We going to step over him all night, or does somebody want his feet?"
- **undertaker** (`silence.still_down.undertaker`): "I'll stand by him a while. It's no trouble. They're mostly quieter."
- **saloon girl** (`silence.still_down.girl`): "Somebody talk to him. My mother always said they can hear you."
- **miner** (`silence.come_round.miner`): "There he is. Bide still, my son. The floor's not going nowhere."
- **saloon girl** (`silence.come_round.girl`): "Welcome back. You didn't miss a thing."
- **town drunk** (`silence.come_round.sarge`): "Present and accounted for. More or less."
- **peck** (`silence.come_round.peck`): "He's getting up. I'd not stand so near him, if I were you."
- **townsman** (`silence.come_round.townsman`): "Easy. Sit a minute before you stand."
- **doctor** (`silence.doctor.leaves`): "Go ahead of me and keep them off him." / "Don't run. If he is breathing I will be in time, and if he isn't I won't."
- **barkeep** (`silence.beaten_goes.barkeep`): "There goes a man good for three more tonight. That's fifteen cents."
- **drifter** (`silence.beaten_goes.drifter`): "Walks like he's borrowed the legs."
- **liveryman** (`silence.beaten_goes.liveryman`): "I'd not hire out a horse that walked like that."
- **bank clerk** (`silence.beaten_goes.clerk`): "I beg your pardon, but oughtn't somebody to go along with him?"

### Your gun, out and left out, then put up
Never within three minutes of a shot. The barkeep's own word on it is #2230's.

- **miner** (`silence.gun_kept_out.miner`): "Put 'un up, my son. I get enough of that underground."
- **drifter** (`silence.gun_kept_out.drifter`): "You going to use that, or does it just like the air?"
- **pianist** (`silence.gun_kept_out.pianist`): "I cannot play to that, if you please."
- **hardware** (`silence.gun_kept_out.hardware`): "That'll go through him and the wall and whoever's behind it. What do you want it to do?"
- **rancher** (`silence.gun_kept_out.rancher`): "There are people at their drink. Put it away, please."
- **shift boss** (`silence.gun_kept_out.shift_boss`): "Count the room. Then count your cylinder."
- **bank clerk** (`silence.gun_kept_out.clerk`): "I beg your pardon. Is that ... is that loaded?"
- **undertaker** (`silence.gun_kept_out.undertaker`): "I'd sooner not measure anybody. Put it up."
- **landlady** (`silence.gun_kept_out.landlady`): "There's windows on this street, and people behind them. Put it up."
- **store wife** (`silence.gun_kept_out.store_wife`): "I taught school. Put that away, and don't let me say it twice."
- **liveryman** (`silence.gun_kept_out.liveryman`): "Fire that by my horses and you'll buy ary one that runs."
- **peck** (`silence.gun_kept_out.peck`): "Is somebody coming? ... Should I be indoors?"
- **barkeep** (`silence.gun_put_up.barkeep`): "There. Now, who was I serving?"
- **miner** (`silence.gun_put_up.miner`): "There. Now us can all breathe."
- **drifter** (`silence.gun_put_up.drifter`): "Good. I'd picked out which table."
- **saloon girl** (`silence.gun_put_up.girl`): "There's a good boy."
- **pianist** (`silence.gun_put_up.pianist`): "So. From the beginning, then."
- **landlady** (`silence.gun_put_up.landlady`): "I guess that's where it lives. Leave it there."

### The street at dusk, late, and on Sunday morning
Each at the hours it's true. The `met` ones answer a kind of moment of their own: you meet a man on his way somewhere, and the
town's passing talk only ever came from a man who'd got there, so nobody walking home had ever said a word. Heard in play:
Peck and the landlady at dusk, the wagonwright going home, the landlady on Sunday morning; the rest are only tested. Few men
are out between half past six and seven, and after eleven: a street with nobody on it stays quiet.

- **landlady** (`dusk.landlady`): "That piano goes till two, and I've men up at four."
- **peck** (`dusk.peck`): "The hammering's stopped. I notice it more when it stops."
- **storekeeper** (`dusk.storekeeper`): "Mrs. Hollis has the book open, so I'm out here."
- **undertaker** (`silence.met.undertaker`): "One beer of an evening. It's surprising who won't stand next to me."
- **storekeeper** (`silence.met.storekeeper`): "She'll have the bar across. I'll have to knock at my own door."
- **liveryman** (`silence.met.liveryman`): "They'll have been listening to that piano all night. Nobody asks a horse."
- **joiner** (`silence.met.joiner`): "He says that shelf's a quarter inch out. It's his floor that's out."
- **wagonwright** (`silence.met.wagonwright`): "Well. ... I'd two beers and I heard the same story twice."
- **swede** (`silence.met.swede`): "Is cool now. Good digging, ja?"
- **night miner** (`silence.met.night_miner`): "Tread soft, my 'andsome. Mrs. Rudd counts who comes in."
- **landlady** (`sunday.landlady`): "Half my rooms want waking for church. The other half want a bucket."
- **churchman** (`sunday.churchman`): "Are you coming up this morning? You can sit at the back. Most do."
- **loudmouth** (`sunday.loudmouth`): "Don't shout. ... Was I shouting? Somebody was."
- **peck** (`sunday.peck`): "You can hear the creek of a Sunday. That's how quiet it is."

## Silences that are right, and stay

- **After a shot.** Nobody has a word about a gun that's just gone off; they beg, or get down. (Found by playing it: the first
  version had the barkeep counting the drinks he'd not poured.)
- **The card table's scenes**, the murder's most of all: nothing here is said while a scene has the room (`scene_on`).
- **A knock where nobody's in**, or once you've left the step.
- **A minute's walk with people about and nobody talking.** Some do as you pass, the most a man says to you is one thing a
  group, and a street that always speaks isn't a street.
- **The end of a quarrel, now and then** (once in eight): the man's own parting word is the line, and it's sometimes the walk alone.
