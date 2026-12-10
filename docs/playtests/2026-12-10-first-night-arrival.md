# Playtest 2026-12-10: the first night's arrival at the saloon

Valley world, night one, 20:24. I walked from the east end of Main Street to the New Occidental,
went in, stood at the bar, sat in at cards, then drew my revolver and holstered it.

**No pictures this time.** The drawn game wouldn't stay up in this container (details under
"What broke"), so I played the whole route **headless**, from the room's readouts and the event
log. I couldn't see whether a laughing man throws his head back. All I could check is that every
laugh has a named man and whether he was in my view. The one screenshot is the loading screen.

![the drawn game stuck on Loading, with the "froze last time" banner](2026-12-10/00-start.png)

## What I did

1. `time 20.4`, `goto 130 0 1.5 270`. The room read "lively" (mood 0.68): 12 in, 10 talking in
   three groups (the card table, the bar, the far end of the bar).
2. Walked west in four stages. A toast at t=50 ("To the last one. And the next."), with three men
   lifting glasses. Laughs from the town drunk and the rancher as I reached the saloon front.
   Only "E: ride somewhere" showed in front (a horse at the rail, I think).
3. Went in through the corner doors. At the threshold the mood dipped (0.53, "calm", music 0).
   One step in, it was back to "lively", with the band marked "wary". That's a nice "stranger
   walks in" beat, if it shows.
4. At the bar the barkeep stood idle at his post, but every E got **"He's busy"**: five tries
   over about 80 s, and G ("Drinks for the house!") too. I never got a drink.
5. Sat in at cards ("E: sit down"). Drifter: "You play? We'll see." I was dealt in, with clear
   prompts. My turn timed out to a check. Standing up cashed my chips (lost my ante). This part
   works and feels good.
6. Drew the revolver in the middle of the room. Everything went silent at once. Five men put their
   hands up, the pianist cowered, and the barkeep said "Hey now. There's no call for that." then
   "Put that up or get out." The liveryman said "Don't shoot! I got a family!" Then I holstered
   and waited about 60 s.

## The murmur along the walk

| Where | at_you_db | Bus | Notes |
|---|---|---|---|
| East end (130, 1.5) | -53.5 | all Muffled | lively, 10 talking |
| 90, -4 | -47.8 | all Muffled | |
| 60, -4 | -43.6 | all Muffled | |
| 30, -4 | -36.3 | all Muffled | toast at the bar (unseen) |
| Saloon front (9.2, -4.5) | -34.2 | all Muffled | two laughs (unseen) |
| Threshold (8.9, -9.6) | -29.7 | card table Room, other two Muffled | mood dips to 0.53, music 0 |
| Inside the doors (9.8, -12.4) | -22.5 | all Room | band "wary" |
| At the bar (15.9, -13.2) | -18.3, later -15.8 | all Room | the undertaker came in, 11 talking |
| Seated at cards | -10.3 | Room | |
| Gun drawn (+3 s) | -80 | Room | "hushed", 0 talking |
| Holstered +12 s / +22 s / +32 s | -80 | Room | still hushed |
| Holstered +47 s / +62 s | -25.1 / -24.6 | Room | "tense", mood 0.10 / 0.15 |

The talk gets steadily louder as you come down the street, about 19 dB over 120 m. It stays
"through the walls" (Muffled) until you're in the doorway. Then it opens up group by group, the
nearest table first. That's right.

## The laughs

In about five minutes I logged 13 laughs (plus grins, lifts, coughs, a hail and two toasts).

- **Every laugh named a man**, and every laugh sound matched a laugh bit by the same man at the
  same moment. No orphan laughs.
- **Only 2 of 13 were "seen":** the undertaker's and the liveryman's. The rest happened behind
  me or off to the side. Standing at the bar facing the barkeep puts the line of drinkers out of
  view. Even facing the loudmouth's group, the storekeeper's laugh behind him was unseen.
- **Table reactions are one-deep.** The first laugh of a burst gets 1–4 reactions (grins, a glass
  lifted, a second laugh). For example, the loudmouth's laugh drew grins from three men and a laugh
  from the saloon girl. But the second laugher always gets nobody (`others: []`).
- I could not see the body. Whether the head goes back and the shoulders go needs a drawn run.

## What broke

- **The drawn game can't run here.** On the first try Vulkan's software driver wasn't installed.
  The game fell back to OpenGL and crashed (signal 11 in the software shader compiler) the moment
  it drew the east end. That happened twice, once with no screenshot at all. I installed the
  driver (`mesa-vulkan-drivers`). After that, the game was killed for running out of memory
  (16 GB box) on the first frame after a `goto`. That happened at 960x540 and again at 640x360,
  even going straight into the saloon. Even standing at the start point, drawn, it sat at 13.3 GB
  showing only "Loading..." and a "Salt Creek froze last time" banner. Headless, the same route
  peaked near 5.0 GB, which is already over the valley's 4,096 MB budget.
- **The barkeep never serves.** He was idle at his post ("at bar_back counter", 0 m from post).
  E for a whiskey and G for a round both answered "He's busy" for about 80 s. The player's order
  says refused, why: "held". On night one, a man who's told to go get a drink can't get one.
- **E went to the wrong man.** With the undertaker beside me at the bar, one E got the
  undertaker's "Good day to you. Was it me you wanted?" At 8:25 pm, "Good day" is also off.

## What was flat or confusing

- **The music.** The fiddler and pianist are in the room, but the room's music part reads 0.15,
  and there was no music in the sounds list all night. Outside, the band reads ""; inside, "wary".
  For the first "wow", I'd expect a tune you can hear from the street.
- **After the gun, the words come back before the room does.** Full, clear overheard lines
  (clarity 1.0) start again 28 s after holstering ("I always sit in Friday"). The murmur stays at
  -80 dB, "hushed", until somewhere between 32 and 47 s, then jumps straight to -25. Men talk
  plainly over a silent room for 20 s.
- **Odd mood spread on the draw.** The nearest men (the miner, undertaker and rancher, 3.5–4.6 m)
  read "calm". The men 6–9 m away have their hands up.
- **Card-table lines while far away.** Earl's and the drifter's card talk ("Three. And make 'em
  good.") went into the log as "said" while I was 80 m down the street. Everything else at that
  range was "overheard" at clarity 0. If that's subtitles, a player gets card calls from a block away.
- After the draw, the murmur's group list put the bar's men under the far end's position, and
  listed nobody at the bar's.

## What was fun

- The walk in: the talk swells, stays through the wall, and opens up table by table as you cross
  the threshold.
- The writing. The loudmouth needling Gallegos about wool ("My name is Gallegos, Mr. Mapes.").
  Earl cheating at cards, the drifter calling him on it, the miner watching "three year" to catch
  him. "Ain't no sheriff tonight, boys!" as a toast on the night the sheriff was shot.
- Cards work end to end and feel like joining a real game.
- Drawing a gun stops the room dead, with good, varied lines. The slow, tense recovery
  (mood 0.15 a minute later) feels earned.

## Top three to fix

1. **Make the drawn valley run in the test container** (lavapipe out of memory or crashing, with a
   5 GB headless peak against a 4 GB budget). Until then nobody can check the "laughing man you can
   see" goal.
2. **The barkeep must serve on night one.** He says "He's busy" indefinitely while idle. Also make
   E go to the barkeep, not the man next to you.
3. **The laughs are mostly where the player isn't looking, and reactions stop at one.** Stand the
   drinkers where the bar-facing player sees them, let a laugh ripple more than one deep, and get
   the band playing so the room reads full from the doorway.
