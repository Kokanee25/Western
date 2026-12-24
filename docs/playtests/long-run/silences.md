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
| The doctor: leaves | 4 | 1 | 2 | 2 |
| The doctor: tends | 3 | 0 | 2 | 2 |
| Your gun still out twenty seconds on | 3 | 1 | 3 | 3 |
| A man out cold comes round | 2 | 0 | 2 | 2 |
| A minute on the street with people by | 1 | 0 | 2 | 0 |
| You standing by with the badge on | 3 | 2 | 2 | 2 |
| A beaten man walks off to the doctor | 1 | 0 | - | - |
| The doctor: done | 1 | 0 | - | - |
| A theft | 1 | 1 | 1 | 1 |
| You in at the saloon's door | 4 | 4 | 4 | 4 |
| A quarrel started | 8 | 8 | 8 | 8 |
| You asked to step in | 4 | 4 | 3 | 3 |
| Your gun drawn | 3 | 3 | 3 | 3 |
| A quarrel over | 8 | 8 | 8 | 7 |
| Your gun put up | 2 | 2 | 2 | 2 |
| A man struck | 7 | 7 | 5 | 5 |
| A man laid out | 2 | 2 | 2 | 2 |
| The doctor: runs | 4 | 4 | 3 | 3 |
| A man shoved | 7 | 7 | 5 | 5 |
| The doctor: told doctor | 1 | 1 | - | - |
| A drink bought | 1 | 1 | 1 | 1 |
| You by a man in the street | 1 | 1 | 4 | 2 |
| Your gun fired | 1 | 1 | 1 | 1 |
| **All** | 84 | 58 | 75 | 70 |

The "after" is with all of #2233 in; it goes in one family a PR, and the lines below are the ones in so far.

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

## Silences that are right, and stay

- **After a shot.** Nobody has a word about a gun that's just gone off; they beg, or get down. (Found by playing it: the first
  version had the barkeep counting the drinks he'd not poured.)
- **The card table's scenes**, the murder's most of all: nothing here is said while a scene has the room (`scene_on`).
- **A knock where nobody's in**, or once you've left the step.
- **A minute's walk with people about and nobody talking.** Some do as you pass, the most a man says to you is one thing a
  group, and a street that always speaks isn't a street.
- **The end of a quarrel, now and then** (once in eight): the man's own parting word is the line, and it's sometimes the walk alone.
