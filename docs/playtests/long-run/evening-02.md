# Evenings 2 and 3: Saturday 24 June 1882 (payday), 21:00 to 01:00, twice

Evening 2 on piece 1's code (PR #2214); evening 3 the same night again with the house's answer in.
Headless (nothing seen, everything read). The badge on from evening 2's middle (`lr_badge`: the bridge runs
with the missions off, so free roam's deputy fact was never set, and nobody could be arrested).

## What happened (evening 2)

- **21:00** Three jabs at the miner at the bar. He said "That the best you got?", then "All right! All
  right!" and covered. The rancher: "Fight!" The barkeep: "You break it, you pay for it!" Then nothing: the
  card game dealt on, the miner stood there.
- **21:04** The loudmouth lifted Don Anselmo's watch at the bar. The barkeep: "Thief! The loudmouth, he's
  got a watch!"
- **21:55** Walking over to the thief I walked between him and the livery man, who were starting on an old
  grudge, and that settled them ("All right. All right."): the town counts it as mine.
- **22:05** Badge on. G at the loudmouth: "You. Turn out your pockets. You're coming with me." "I never
  took nothing." The barkeep: "Well, I'll be. The loudmouth, in irons." I walked him out and strode ahead to
  the jail; ten metres ahead of him he was let go, with thanks: "Obliged, deputy. Won't happen again."
- **23:30** Back in. The rancher, to my face: "The deputy turned Rufe loose, right here. That's what the
  loudmouth says, anyhow."
- **00:20** The miner again: two jabs ("Enough!"), and two haymakers at a man who'd quit. Down cold on the
  second. The rancher: "He's down. Leave him." **The barkeep: "I'll get Doc! Don't move him."** and he ran
  (piece 1's fix: on evening 1 the man lay there an hour). Earl, from the table: "Who is it? Can you see who
  it is?"
- **00:22** The loudmouth, to me, ten seconds on: "A man went down by the saloon. I never saw what took him."
  The miner, flat on the boards with a concussion: "You lost?" The rancher: "I went for Jory, right here.
  Fists and all." (He'd shoved the miner off his spot as he fell into it.)
- **00:30** The doctor came with the barkeep, knelt by the miner four minutes and said nothing. The barkeep
  went back to his bar and argued with Rufe about glasses, a man on his floor and the man who put him
  there standing at his rail.

## What happened (evening 3, the house's answer in)

- One jab at the rancher. His friend the livery man came in on his side ("Leave him be!"), and the two of
  them hit me forty-odd times in a minute. I landed one more. "Hurt, but steady." It never ended: they'd
  have gone on all night. The barkeep, three seconds after the first blow: "I'll not have it in my place.
  Once more and you're out." The room talked through all of it ("You sitting in Friday?").
- Again, on the miner: a jab (warned), he cried enough, three more. **"He's had enough, damn you! Get out
  of my place. Out!"** The barkeep came round the bar: "You heard me. Out." A shove. "Don't make me say it
  again." A shove. While he did, the rancher started on the saloon woman ("Sit with me a while. I'm good
  company." "Somebody get this man off me.") and the livery man and the loudmouth fell out: the deputy, being
  put out of the saloon, with two things going on he's wanted for.

## A story nobody scripted?

Yes, evening 2's middle: I meant to arrest a pickpocket, broke up a quarrel by walking through it, lost my
prisoner by walking too fast, and came back to hear the room saying the deputy had turned him loose. All of
it the systems'. And evening 3's end is a good scene by accident.

## What broke

1. **The room talks through a fist fight** (the barkeep: "You sitting in Friday?"; the day's news told to me
   mid-fight). A fist wasn't on the room's list of trouble. *Fixed in piece 2.*
2. **Nothing answers a fight you start**, beyond one shout. *Piece 2: warned, told out, walked to the door,
   nothing poured till morning.*
3. **The news of a fist fight is wrong and told to the man who did it** ("A man went down... I never saw
   what took him"; "I went for Jory"). TownNews doesn't hear a fist (`hit_fist`). Waits on PR #2182
   (`town_news.gd` is its file).
4. **A man lying hurt says a standing man's line** ("You lost?" from the floor).
5. **A fight with a man who fights never ends** unless you win or walk seven metres off for four seconds:
   forty blows, no change in him or in me. (The brawl's piece.)
6. **A prisoner left ten metres behind is "let go", and thanks you.** You didn't let him go: he slipped off.
7. **"He's drunk. G: walk him to the jail"** shown as I arrested a sober thief (the town drunk was near).
8. **Happenings start in the middle of a fight** (the pestering began a second after the first blow).
9. The doctor tends a man in silence; the man he tends says nothing to him either.

## What was dull

- Still nobody starts anything with me. The saloon woman's "Somebody get this man off me" is the nearest
  thing, and it's said to the room.
- Being told out costs one night's drinks. Nobody outside the saloon knows or cares (the news, again).
