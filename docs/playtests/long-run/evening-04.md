# Evening 4: asked for help (2026-12-23, after piece 2)

Dev bridge, headless, `--world=valley --try=fps --try=brawl --no-murder`, badge on (`lr_badge`), the clock set to
21:45 and into the bar room. Two short evenings, both to play the new asking.

## What happened

**First.** The barkeep to the miner: "No more tonight. Get to your bed." Six seconds on, to me: "Deputy. The
miner's had his fill and won't go. See him out for me?" A fight began at the other end of the bar the same moment
(the loudmouth and Don Anselmo, a grudge). I turned to look at it and the game read the turn as a shake of the
head: the fight stopped ("All right, deputy. We're done.") and the barkeep took it for my answer: "No? Then mind
my bar." He told the miner out himself; the miner went: "There's other saloons." A minute later Sarge was telling
it: "The miner wouldn't go home, and the barkeep walked him out by the collar."

**Second.** The loudmouth this time. "Deputy. The loudmouth's had his fill and won't go. See him out for me?" He
kept at it: "I'll go when I've a mind to." "You'll thank me come morning. Go on." "You poured the rest quick
enough." I walked up, G: "Come on. You're sleeping this off in the jail." "All right, all right. I can walk." The
barkeep: "That's a help. I'll remember it." He kept two and a half metres behind me the whole way to the jail (the
keep-up from piece 2, live), went in at the door: "Wake me for breakfast." The barkeep holds the kindness: a glass
on the house the next time I'm at his bar on a later day.

## A story nobody scripted

The first one. Asked to see a drunk out, I looked away at a fight, stopped the fight without meaning to, refused
the barkeep without meaning to, and was told to mind his bar while he did my job. Three systems reading one turn
of the head.

## What broke

1. **One turn of the head answered two things**: the shake stopped a fight across the room and said "no" to the
   barkeep. Fixed here: a yes or no to the asking counts only when you're facing the man who asked. The bridge's
   `look` snaps the camera, which a real mouse doesn't; whether a real player's glance reads as a shake needs
   hands on a mouse.
2. **The news said "walked him out by the collar"** when the barkeep had only told him across the bar. Fixed: the
   line now says he had to send him home himself.
3. **G facing a man's head at arm's length doesn't take him**: the rule is 25 degrees of his chest, and his head is
   further off than that up close. I got "Hands where I can see 'em!" instead of the walk to the jail. Not fixed:
   needs a look at what G faces across all its uses.
4. Sarge told me the news of the miner I had watched go. The news file again (waits on #2182).

## What was dull

- Jumping the clock to 21:45 fires every planned happening inside half a minute: a quarrel, a pestering, a fight
  and the drunk at once. That's the bridge's doing, but it shows the room has no pacing of its own between them.
- The asking is the only thing anyone starts with you. A debt and a lost horse were named; the debt comes with
  payday's slate. A horse can't stray: horses don't walk.
