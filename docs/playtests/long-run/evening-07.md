# Evenings 7 to 9: an appointment kept, and three breaks the full room showed (#2206, pieces 6 and 7)

Saturday 24 June, the valley, headless, badge on, no murder, `try brawl` and `try fps` on, four starts of the
same evening. Nothing was seen but the film's stills (`brawl.md`, "The clips"): the rest is the game's own
events, screen text and values.

## What's in now

- **The nine payday men speak to you** (piece 6). Stand at a man's table while he's talking and he may turn
  to you: his name the first time ("Lindqvist. I dig for Mister Colby. You, I hope I don't dig for."), the
  badge once ("Deputy! You want a door for that jail, a rack, a gallows, you come to me. Not the gallows. I
  didn't say that."), then a line of his own. Only on a payday in the saloon: they're nowhere else.
- **The people's card lines** (piece 6): sixteen as passing lines tied to where they're true (the undertaker's
  own box under his bench, said at his shop), five as overheard exchanges with an answer written.
- **An appointment** (piece 7). Up to an hour and a half before a debt's asking that the day has planned, the
  one owed says so to whoever is beside her, with the sum and the hour: "I'm owed four dollars by the section
  hand, and it's payday. Come half past eight I'll have it or I'll have words." At 20:11 she walked to his
  table and asked (the second start; each start plans its own hours). The town keeps it whether you're
  there or not.

## What broke

1. **Her line was logged as said and nobody heard it.** Speech refused it: every `happen.` line needs a
   happening running, and this one is said before. Fixed (its own entry in `config/speech.json`; it needs the
   plan and a listener). Found only because the long run's bridge now lists what Speech turned down
   (`lr_refused`).
2. **A quarrel that began where I stood ended in its first second.** I was at the section hand's table when
   she came for her money: "That money. When?" / "All right, deputy. We're done." The rule read "the deputy is
   between them". Stepping between is a step now: you must have been off their ground since it began. The same
   for a fight.
3. **I broke my back standing still.** In the full room a man came for his spot ("You're in my spot."), I was
   wedged between bodies with my feet off the floor, and my fall speed built for twenty seconds while I went
   nowhere. Touching down: "You land hard: foot broken, thigh broken, ribs broken ... back broken, aorta torn",
   and I woke at the doctor's at 00:35. A landing now hurts by the drop really fallen. Seen once in four
   starts; it needed the crowd payday brought.
4. **Lines printed over each other** (from the film's stills): the overheard line sat where the spoken lines'
   second row comes. It sits above them now.
5. **The piano player sat on the gallery, four metres over his piano, and the piano played.** I asked whether
   the band was playing: it was, and the Professor's place read "coming" an hour after he came. Every night,
   ordinary nights too, he walked in at the front door at seven, straight up the open stair's rail and sat
   down in the air over his stool (`[10.6, 5.01, -22.35]`, the stool at `1.11`). No place in the room has a
   clear sweep to the stool, in under the gallery, and the way he was given instead was a straight line from
   the door, which crosses the stair. A man with no way found now goes by the nearest place to his post
   (`CivilianBrain._guessed`); he crosses the floor and is at his stool by nine minutes past. Nothing was
   seen, so whether the fiddler's and his hands look right is still nobody's judgement.

6. **The appointment was said into the murder's silence** (found by GitHub's tests, not by play: I play with
   the murder off). At the card table, Cody's gun still out and Earl on the floor, the saloon woman told her
   neighbour about her four dollars. And on the murder's night nothing planned ever comes, so it wasn't even
   true. She says it only while the asking itself could start.
7. **A card test counted a man talking to nobody.** "The table still talks over an hour" wanted 40 lines; it
   had 47 on main because a payday man who'd run from an earlier test's shot was still out in the street,
   saying card lines to no one. With him back at his table it read 38 (nobody hears the same words twice a
   day). The test asks its own question now: lines in most of the hour's ten-minute windows.

## What was dull

- **The street at dusk on a payday.** I walked it for an hour and ten minutes of the town's time, the store,
  the hotel, the livery and back (18:45 to 19:55): two lines were said to me, and the screen showed "E: ride
  somewhere" eleven times. The men who come in for payday are in the saloon or nowhere. Not fixed: what the
  street needs is people with a reason to be on it at dusk (men tying up, #2154, needs horses that walk).

- The debt went unpaid three times out of three: once by my standing between by accident (2), once because
  the bridge's clock jump broke the quarrel up, once because another quarrel was mine to answer first (T went
  to the loudmouth and the liveryman: "Hell with this. Hell with you."). The paid path is in the lab's test and
  I still haven't had it in the room.
- Two planned quarrels within ten minutes of each other: only one runs at a time, so the second waits, and
  the first ended early both times.

## A story nobody scripted

The second start, as it went. A little after seven the saloon woman says to the one beside her that she'll
have her four dollars off the section hand by half past eight. At eleven minutes past eight she crosses the
room to his table, where the new deputy happens to be standing over the young Cornish miner. She gets as far
as "That money. When?" and the section hand, with the badge at his elbow, says "All right, deputy. We're
done." and keeps his four dollars (break 2: I had done nothing). A minute later the loudmouth and the livery
man are at it across the room over an old grudge; the deputy tells them to break it up; the livery man says
"Hell with this. Hell with you." and walks out. She is still owed it next Saturday.
