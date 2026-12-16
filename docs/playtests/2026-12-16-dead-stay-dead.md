# Playtest 2026-12-16: does the town deal with a dead man believably over two days?

Blind playtest (no source read), valley world, dev bridge. **No screenshots**: the drawn game could not
run in this container. Under xvfb it first had no Vulkan driver (`VK_KHR_surface not found`), fell back to
OpenGL/llvmpipe and crashed (signal 11 inside LLVM shader compiling) on the first `goto` away from the
start, twice; after I installed `mesa-vulkan-drivers` (lavapipe) the Vulkan game was killed for lack of
memory on its first `goto` (15 GB box). So everything below was played **headless** and judged from
`read`, `events`, `read look` and positions only. I could not see the body, the coffin or the headboard,
so I cannot say what any of them *look* like, or whether the marker carries a name and dates.

One testing command used: `clock on` on day 3. After `time HOUR` the clock stands still (`read all`
showed 14:00 for 5 real minutes of `wait`), so nothing in the 14:00-17:00 burial window happened until I
switched it back on. Every earlier step was also played with the clock stopped at the hour I set.

## 1. The killing (day 1, 12:00) - works

- At the hotel's boardwalk: `townsman` (model storekeeper_s1_talking), leaning at `hotel_walk`, 9 m off.
- `read folk`/`read people` give him no name, just "townsman". (His name turned out to be **Lyman
  Peck**: the preacher and the loudmouth said it at the funeral, two days later.)
- Drew the revolver, aimed at his head, `shoot 2`:
  `townsman: "Please, mister..."` (when the gun came out) - `townsman hit in the head` -
  `townsman died (brain)`. Then `barkeep: "That was a shot."`, `loudmouth: "Lord almighty!"`,
  `town_drunk: "Everybody running every which way. Same as Shiloh, only nobody's paid."`,
  `undertaker: "Where'd that come from?"`, `liveryman: "Who's shooting?"`, later
  `loudmouth: "Is he done, you reckon?"`.
- He fell at **(46.0, 0.85, -9.4)**, on the hotel's boardwalk. Verdict: **works**, good reactions.

## 2. 3 pm: is the body still there? - works (with an odd calm around it)

- Went behind the buildings (`alley_n4_back`), `time 15`, waited 30 s, came back to `hotel_w_foot`.
- He was still exactly where he fell (`read people`: dead, 46.02, -9.38; `read look`: "townsman
  (person)" at 4.1 m).
- **Odd:** the landlady sat on the hotel porch and the drifter leaned on the hotel steps, ~16-18 m from
  the corpse, both "calm", although `read news` shows both knew of the killing (drifter saw it, told the
  landlady). Nobody stood over him, covered him, or kept away from the spot.
- **Odd:** the loudmouth and the undertaker *saw* me do it (`read news`: who: harlan), yet when I walked
  back past them everyone was calm toward me. No one fled, glared or sent for the law.

## 3. Night: is he taken away? - works, but the taking is never shown

- `time 21`, watched from the street 17 m off. Within ~30 s the undertaker came (state `called`),
  walked to the body and said:
  `undertaker: "The townsman. Shot. I'll want his other name for the book, if anybody has it."`
  Nice line - but it calls him "the townsman" to the player too.
- Then he **stood beside the body for 3+ real minutes** and did nothing while I watched.
- As soon as I went out of sight (`alley_n4_back`), within 60 s the body was gone and the undertaker was
  already walking home alone. `read folk` now says the townsman's state is **`buried`** - on the night he
  died. Later his body read at (108.9, 0.8, -19.5): inside the undertaker's back room.
- Verdict: **works** (he's gone, he's at the undertaker's) **but odd**: the carry only happens unseen -
  a player who waits by the body waits forever. And no helper ever came.

## 4. Next evening (day 2, 18:30): in a coffin in the shop window? - works

- At 18:30 the undertaker's front door opened with E (the screen said "E: open the door").
- At first the body was mid-shop (112.6, 1.4, -15.0) inside `valley_undertaker_dress_display_1_coffin`;
  a few seconds later he read at **(108.0, 1.5, -10.5)** in `valley_undertaker_dress_window_1`, right
  behind the front window.
- From the boardwalk outside (108.2, -6.5) `read look` hits `glass of valley_undertaker` (window pane)
  and `look townsman` says you can see his left thigh through it; something called **"Rubble"** at 3.7 m
  is listed as in the way. Rubble inside a tidy shop window sounds wrong (a collision name for the
  coffin or dressing?), but I couldn't see it.
- Verdict: **works** by the numbers; I couldn't see whether it reads as "a man laid out in the window".
  He jumped from the back coffin to the window coffin while I stood in the shop - I didn't see anyone
  move him.

## 5. Does the town talk about him? - mostly broken

- Day 1, after the killing: only the shot lines above, the undertaker's "his other name for the book",
  and that night in the saloon `loudmouth: "Ain't no sheriff tonight, boys!"`. The saloon laughed and
  played poker all night as if nothing happened.
- Day 2 was marked `uneasy` by `read folk` - good - but in about 2 minutes on the street (10:00 and
  13:00) **nobody said anything at all**.
- Day 2, 20:00, in the saloon for ~2.5 real minutes: one line to me,
  `saloon_girl: "Somebody was shooting, out by the hotel. Two shots, near as I could tell. The loudmouth told me."`
  - a day and a half after a man was killed and laid out in a window, she only knows of "shooting".
  Everything else overheard was ordinary (wells, letters home, a stolen saddle, the stuck piano key).
  Nobody named him or mentioned a death, a body, or a funeral tomorrow.
- **No line named him until the funeral** (day 3). Verdict: **broken / thin** - news says half the town
  knows ("killing", whom: townsman) but almost no one says it.

## 6. The burial (day 3, 14:00-17:00) - half works

What happened:
- At 14:00 (clock stopped, see top) five people were **already standing at the cemetery** in a group at
  (-91..-95, 10.5, -197..-200): **churchman, landlady, loudmouth, storekeeper, liveryman**. The
  liveryman read 12 m from me in town at one moment and at the graveside 20 s later.
- After `clock on`, at about 15:00-15:20 the words were said (events):
  - `churchman: "Man that is born of a woman hath but a short time to live, and is full of misery. He cometh up, and is cut down, like a flower."`
  - `churchman: "We therefore commit his body to the ground; earth to earth, ashes to ashes, dust to dust."`
  - `churchman: "Mr. Peck bought six lots at the west end ahead of the railroad, and I believe he walked out to look at them every morning, rain or not."`
  - `landlady: "Three weeks, and the room. I'll not ask it of anybody. Saturdays I'd say his name, and he'd touch his collar."`
  - `loudmouth: "Lyman'd stand there and let me talk, the whole of it. There's nobody else in this town ever— Who am I going to tell it to now? Hollis?"`
  - `churchman: "Amen."`
  These are the best lines in the whole run: specific, human, sad.
- **The undertaker never came.** He stood in his shop (113, 0.7, -20) all day 3, state `called`, while his
  schedule said "general_store errand" / "carpenter_walk stand". **No coffin was carried up.** I saw no
  coffin, no helper, no lowering (no event for it). By the end of the service `read people` no longer
  listed the body at all: it just stopped existing in the window.
- No "preacher" turned up (`read folk`: preacher "out" all three days, no schedule); the churchman read
  the service, which is fine.
- Walking back: the loudmouth went straight to the saloon bar; at 16:58 the **landlady, liveryman and
  storekeeper were still standing in a line at z = -186.2** (just below the graves, likely the gate) for
  over two real minutes, states "act"/"going" - looked stuck.
- Afterwards: `read look` scanning around the spot found **`GraveEarth`** at about (-97, 10.6, -199) - a
  mound - and **`headboard_5`** at about (-93, 10.6, -201..-203) next to it (plus older
  `headstone_arched_2` and `wood_cross_18`). I could **not** tell if the headboard is new or old, or
  whether it carries his name and dates (no picture).
- Verdict: **half works**. Mourners and words: yes, and good. Coffin carried by two men, lowering,
  undertaker present: **no** - the body vanishes. Mound and marker: something is there; name unknown.

## Other bugs and oddities

1. **`time HOUR` freezes the clock** (`read all` frame.clock stayed at the set hour for minutes of
   `wait`). Any "set the hour, then wait" test - including this brief - silently plays with time stopped.
   Needed `clock on`.
2. **The undertaker stuck in `called`** from the evening of day 2 through day 3 (stood in his shop, missed
   his errand and the funeral).
3. **The dead man's `read folk` row keeps his living schedule** ("15.0 at hotel_walk lean",
   "18.0 in hotel supper", "13.0 at livery_gate stand") and reads `buried` from the first night on.
4. **Townsfolk don't react to the known killer**; the saloon girl tells me about "the shooting" as news.
   Everyone "calm" to me for three days.
5. **People jump long distances** (liveryman town -> cemetery in ~20 s; loudmouth gate -> saloon bar
   within ~90 s; the body back coffin -> window coffin in seconds while I was in the room).
6. `sleep bed` puts you in a bed somewhere (day 1: behind the undertaker's at (116.8, -26)).
7. "Rubble" named as blocking the line of sight inside the undertaker's window.
8. No proper name anywhere a player can find before the funeral ("townsman" in `read people`; the
   undertaker asks for "his other name").
9. Environment: the drawn valley can't be played in this container (no Vulkan ICD; GL fallback crashes in
   llvmpipe; with lavapipe installed it runs out of memory). Playtests that need pictures here won't get
   them.

## The two things I'd fix first

1. **Make the coffin's journey happen in the open**: the undertaker (with a helper) should collect the body
   even when the player is watching, and on burial day carry the coffin from the shop to the grave,
   lower it, and walk back; today the body only ever vanishes off-screen, and the undertaker misses his
   own funeral (stuck in `called`).
2. **Let the town talk about the dead man between the killing and the funeral**: name him (Lyman Peck)
   in lines on day 2, in the street and the saloon, and treat the player as the man who shot him. The
   funeral lines prove the writing is there; the two days before it are silent.
