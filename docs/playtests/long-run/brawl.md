# The brawl, played and measured (#2206, evening 5)

`try brawl` in the valley's saloon B at half past eight on payday, about thirty fist fights through the
bridge's `lr_fight MAN STYLE` (experiments/long_run/bridge.gd): the game's own buttons pressed on a timer
(`jab` a tap each 0.6 s, `hay` haymakers, `jabhay` a jab then haymakers, `guard` cover through his swing and
a jab in the opening, `still` one jab and then nothing, `cover` one jab and then the guard held). Every
figure is the fight's own log on the game's clock. The house's answer to a fight (piece 2) was switched off
for these, so a fight ran to its own end. Headless: **nothing here was seen**; the clips are a GPU job
(below), and the feel is Sean's to judge.

## What was measured, before any change

| What | Figure | Reads as |
| --- | --- | --- |
| Press to hit, a jab | 0.18 to 0.20 s (a 0.05 s tap, then 0.12 s) | Quick. But the punch waits for the button's **release**: hold 0.2 s and it's a haymaker, so a jab can't go on the press |
| Press to hit, a full haymaker | 0.78 s (0.6 s held, 0.17 s) | Slow by choice; 90 J against a jab's 25 J |
| His swing | 0.78 s wind, lands at 1.04 s, every 1.6 to 2.6 s | A second to see it and cover: every swing the harness covered was blocked (18 of 18; the blows that landed in those fights were a friend's, while the guard was down) |
| Jabs a hot man takes before he covers | 3 to 5 (will 0.58 to 0.78; 0.07 off a blow) | 2 to 15 s of fight |
| A jab each 0.6 s | He never lands one: each blow knocks his swing out of him | Mashing the button wins every time |
| A jab, then a full haymaker | **Down in 1.7 s**, three men of three (a concussion past 45 J) | The fight's over before it starts |
| The counter after a block | Missed 4 of 6: your reach was 0.75 m, he stands at 1.05 | The one skilful thing in it didn't work |
| A fight you stop fighting | **Never ends**: two men, 18 blows on you in 60 s, still going | 40 J blows can't put Harlan down, and nothing made him stop |
| A man who covers and is let be | Stood covering **42 s** before stepping off | He wants out and you've let him go |
| What to press | Nothing on the screen | The guard is Ctrl; nobody would find it |
| His friend | Joins at your first blow, every time one is in the room | Good: the room has sides |

## What changed (PR "piece 4", inside the brawl's own rules; the foe's mind is the port's, the lab has none)

1. **A fight ends.** A man who's had enough and is let be steps off after 3 s (a wall behind him or not). A
   man still fighting who lands three on you unanswered, or swings at your guard for 12 s, has made his point
   ("That'll learn you.") and leaves it.
2. **Your reach is 0.95 m**: the counter after a block lands (7 of 7 since).
3. **A wound haymaker can be read**: a man still fighting, not mid-swing, gets his arms up by his nerve (30% to
   75%; half that if your jab has just staggered him), and it lands on his forearms. A jab to set it up is now
   worth something; the haymaker out of nowhere usually isn't.
4. **The keys are on the screen** when a fight starts, for five seconds.

## The same fights after

| Fight | Before | After |
| --- | --- | --- |
| One jab at the rancher, then nothing | Never ended (his friend and he, 18 blows a minute) | 9.9 s: six blows between them, "Had enough? Thought so.", both walk off |
| Guard and counter, the miner (will 0.58) | 21.4 s, 2 of 6 counters landed | 7.7 s: jab, his swing blocked, the counter lands, he covers, steps off |
| Guard and counter, the loudmouth (will 0.78) | not played | **21.1 s: four of his swings blocked, five jabs landed, he covers at 15 s and backs off at 21**. The best fight of the lot |
| The guard held, the miner | not played | 12.8 s: four swings on your arms, he gives it up |
| A jab then haymakers, the miner | Down in 1.7 s | The haymaker lands on his forearm (93 J, a bruise); he covers and backs away |
| A jab each 0.6 s, the rancher | He covers at 1.7 s; the fight with his friend never ended | He covers at 1.7 s, off at 6; his two friends have five blows on you and it's all over at 15 s |

The worst fight after: the haymaker meant for the loudmouth met the town drunk, who had wandered between;
his hand broke on the first and he was on the floor at the second (3.0 s). True to the room, and it will
read as a mistake of the game's unless the picture shows him stepping in.

## Still wrong, and whose it is

- **Mashing jabs still wins** (each blow cancels his swing; 0.6 s between jabs is less than his 0.78 s
  wind). Inside the rules the fix would be that a jab only stops a swing in its wind, or that a man hit
  three times running covers and comes back: a rule of the fight, so ChatGPT's or Sean's call, not tuned here.
- **A punch goes on the release.** A jab on the press and the haymaker on a hold past it would need the
  lab's input model (ChatGPT's source).
- **Nobody is ever hurt but by a haymaker to the head.** Jabs bruise; body blows do nothing a fight can use.
  No wind knocked out, no split lip, no blood: the lab's reactions (BRW-10) are the head and chest going
  back, and that's all there is to port.
- **Harlan can't be put down by fists**, so a lost fight is a lost argument only. With the quiet end that's
  bearable; a real loss (on the floor, your purse lighter) wants a rule for it.
- **With `try brawl` on the bench's `brawl` scene reads people 4.9 to 5.4 ms** against 4.0 (the same without
  this piece: 4.94). It was over before this piece and still is: to settle before it's on for everyone.

## What can't be judged without hands on it (Sean)

- Whether a hit **reads**: the camera's kick and the thump when you're hit, his head going back when he is.
- Whether his swing's wind (0.78 s, the right hand only, `reach_to`) can be **seen** coming in a lit room,
  with the hat brims and the smoke; the numbers say there's time, not that you'd notice.
- Whether Ctrl for the guard is reachable while the mouse hand is punching, and the same on a pad (B).
- Whether release-to-punch feels late.
- The grab, the drive, the pin and the throw: the tests hold their rules; none was played here.

## The clips

One GPU film, two fights in the valley's saloon B on payday night, played by the harness
(`docs/playtests/long-run/brawl_clips.txt`; RunPod RTX 3090, 39.8 pod minutes, **$0.15**): on the
`gpu-renders` branch at `long-run-brawl-clips/film.mp4` (98 s, 1280x720), linked from the runner's comment on
#2206. I looked at eight stills from it, not the motion.

- **The best, 0:29 to 0:50: guard and counter with the loudmouth.** He stays square in front of you the whole
  fight, close and lamplit, with the saloon woman watching over his shoulder. Four of his swings blocked, five
  of yours landed, he gives up ("All right! All right!") and the barkeep says what started it. The keys are on
  the screen. This is the fight to show.
- **The worst, 1:03 to 1:33: jabs at the rancher.** After the first blows he backs round the post by the card
  table and the harness, which doesn't turn, goes on jabbing at the post: most of the clip is a post and your
  own arm. A player turns with the mouse, so the film says nothing about that; what it does show is that
  nothing in the fight keeps the man in front of you, and that a man who has said "All right! All right!" can
  be out of sight when he says it.
- **Seen in the stills and not judged:** the loudmouth's lower face after five jabs is a dark red mask with
  pale chips (the hurt's drawing: ChatGPT's and art's, not touched here); your fists fill the lower third of
  the screen at guard.
- **Found in the stills and fixed** (piece 7): with three people talking at once the overheard line was
  printed over the spoken lines' second row.
