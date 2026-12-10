# Playtest 2026-12-10: one evening in the valley, as deputy (small happenings)

Run headless (no pictures): `--world=valley --no-murder`, the deputy's badge pinned on (`ans_badge`), the clock
running from 18:45. Played by `events`, `read all`, `read people`, `read folk`, `read regard` and `read news`.
About 23 real minutes of game.

## What I did

- **18:45-19:24.** Walked into saloon B's bar room. Only the barkeep there; everyone else was "at supper".
  By 19:24 the room had filled: barkeep, the loudmouth (Rufe), the miner, the town drunk (Sarge), the
  saloon girl, the pianist, the fiddler, the liveryman, later the rancher, Earl, the drifter and the storekeeper.
- **19:20-20:10.** Watched. The room talked a lot and it was good:
  - barkeep: "God damn it, Rufe, set it down like you paid for it!" / loudmouth: "I did pay for it!" /
    barkeep: "You paid for the whiskey. Them glasses come up from Denver in straw, and half of 'em don't come."
  - Sarge, at me: "Well, look at this. A brevet! ... Salute me, Brevet, I outrank you sober."
    loudmouth: "That ain't even funny, Sarge."
  - loudmouth: "Stand me one, Jory, and I'll tell you what Hollis's wife said about the widow Rudd." /
    miner: "I board with the widow Rudd. ... She keeps my bed when I'm short. I'll hear nothing, Rufe."
  - The miner, behind me: "Huh. That's where I stand." (I was in his spot at the bar; I stepped aside.)
  - The pianist and fiddler argued about a stuck C and what key a tune is in.
- **About 20:10 (the theft).** I was standing a few metres from the bar, not looking. The events showed only:
  barkeep: **"Thief! Right there!"** Nothing said who or what. Then, about half a game hour later, barkeep:
  **"Some law. The rancher could've been killed."** So my first "occasion" was, in effect, ignoring it,
  though by accident: I didn't know what had happened.
- **20:25.** Guessing from `read news` (a record "loudmouth / rancher") I walked up to the loudmouth.
  As I arrived he said, out loud, **"I took a watch off the rancher, right here."** I faced him close and pressed
  G: screen: *"You. Turn out your pockets. You're coming with me."* loudmouth: "I never took nothing."
  rancher: "What's the loudmouth done?"
- **20:26.** I pressed G again, meaning to insist. Instead the screen said *"Go on, then. Don't let me
  catch you at it again."* loudmouth: "Obliged, deputy. Won't happen again." rancher: "Guess the loudmouth
  learned his lesson." So I'd let him go without meaning to. Nobody asked me to walk him anywhere.
- **20:30-22:20.** Back by the bar. Poker at the table (Earl, the drifter): "Four kings. Clean deck, boys.
  Clean as Sunday." The drifter: "Cut 'em where I can see, Earl. ... Twice last night. I let it go by."
  The miner: "Earl takes a dollar off you every time he deals ... Three year, and I've not caught him at it
  yet." The rancher told the barkeep about his drowned brother and the creek below the Baron's wire.
  Repeats of the evening: loudmouth: "The deputy arrested me, right here."; Earl: "The deputy turned the
  loudmouth loose, right here."; loudmouth at 22:00: "Ain't no sheriff tonight, boys!"
  The barkeep about the whiskey: "Somebody's been at it with a dipper, then, and by God it ain't me. I'll sleep
  down here tonight." (A second small trouble hinted at, but nothing came of it before I left.)
- **22:00-22:30.** Tried to walk out to the street. Couldn't (see What broke); jumped to the saloon steps.
  The street was empty at night. No second incident happened all evening.
- **22:58.** Saw the screen offer "He's drunk. G: walk him to the jail to sleep it off" earlier, by Sarge, so
  went after him on the street to try it; he walked off into the livery to sleep and `walk` said "no way there".
  My G at nobody gave "Hands where I can see 'em!".
- **23:00.** Walked to the jail; `sleep` there said "no bed here"; `sleep bed` put me by a bed and slept:
  "You sleep till dawn. Day 2, 06:00. Saved." Worked.
- **Day 2, 06:00-13:40.** Waited in the jail till 10:00, then tried to walk to the townsfolk. Couldn't get out of
  the jail by walking (see below), lost until 11:40, jumped to the jail steps and walked the street to 13:40.
  Heard only: Sarge: "Noon, Brevet! I been drunk two hours and you ain't done a thing yet. One of us is working."
  barkeep: "Sarge. Inside, or quiet." loudmouth: **"The deputy let me go, by the saloon."** Nobody else
  mentioned last evening, though `read news` says the doctor, storekeeper, landlady, store wife, liveryman and
  undertaker all know of the arrest and the letting go.
- `read regard` the next day: the whole town "wary". Rancher's trust in me the only negative (-0.08);
  loudmouth's liking -0.34. Everyone shows me "look_away".

## What broke

- **The second G let the thief go.** I pressed G once (arrest), then G again to insist, and that released him
  with a warning. Nothing on screen said the second G would do that, or what the choices were after "Turn
  out your pockets". A deputy who presses the shout key twice in a scuffle will free every thief.
- **After the arrest nothing happened.** No "walk him to the jail", no watch given back, no pockets turned out.
  The rancher never got his watch back as far as I could tell.
- **Couldn't walk out of saloon B's bar room.** From inside, `walk saloon`, `walk saloon_steps`, `walk 8.9 -9.45`
  and `walk 8.9 -4` all stopped at the front wall (about x 16, z -10.5) after moving 0.1-2 m. I had to `goto`.
- **Couldn't walk out of the jail after sleeping.** `sleep bed` left me inside; then every `walk` (to the drunk,
  the churchman, the undertaker, the liveryman) stopped after 0-8 m or said "no way there", from 10:00 to 11:40.
  `goto jail_steps` got me out.
- `walk landlady`, `walk churchman`, `walk townsman`, `walk smith` answered "no way there" from the street at
  noon (the landlady was in the store, the others on the street). `walk town_drunk` also "no way there" once
  he'd gone into the livery.
- `sleep` standing in the jail's doorway said "no bed here"; only `sleep bed` worked.

## What was flat or confusing

- **I couldn't tell the theft happened.** The only clue was "Thief! Right there!" with no name and no thing.
  I had to look in `read news` to learn it was the loudmouth and the rancher. A player would need to see it, or
  hear the rancher cry out ("My watch!"), or the barkeep name him.
- **The thief confesses out loud.** As I walked up, the loudmouth said "I took a watch off the rancher, right
  here." It sounds like a stage direction, not a man. Same pattern later: "The deputy arrested me, right
  here.", "The deputy turned the loudmouth loose, right here.", "The deputy let me go, by the saloon." They read
  like a log being read out. The thief bragging about the arrest might work if it sounded like bragging.
- **The victim didn't care.** The rancher never said he'd lost anything. When I arrested Rufe he asked "What's the
  loudmouth done?". He sat on drinking and talking about his brother.
- **"Some law. The rancher could've been killed."** Odd for a pocket watch taken quietly.
- `read news` calls every record "rough", the theft included, and it lists me as doing something "rough" to the
  rancher at 20:20 (I hadn't touched him) and something at the saloon at 11:47 the next day while I was on the street.
- **Next day, no gossip.** Six townsfolk "know" about the arrest and letting go, but none said a word as I walked
  past. Only the thief himself talked about it.
- **Everyone stayed "calm" all evening**: no mood changed at the theft, the arrest or the release.
- **People stand still.** From 19:50 to 22:20 almost every man stood in the same spot to the decimetre (miner
  2.0 m behind me, rancher 3.7 m behind me, the whole time).
- The prompt "E: ride somewhere" fired a dozen times in a few seconds while I stood by the saloon at noon.
- Only one happening in nearly four game hours; the dipper (watered whiskey) story went nowhere while I was there.

## What was fun

- The bar room's talk is the best thing in it: the glasses "come up from Denver in straw", the miner who boards
  with the widow Rudd and will "hear nothing, Rufe", the pianist's stuck C, Earl's poker lines and the drifter
  watching him cut ("Twice last night. I let it go by."), the rancher's drowned brother. It feels like a room
  of people with lives.
- Sarge the drunk calling me "Brevet": "Salute me, Brevet, I outrank you sober" and next noon "I been drunk two
  hours and you ain't done a thing yet. One of us is working." Funny, and pointed when I had in fact let a thief go.
- The miner's "Huh. That's where I stand." when I took his spot at the bar.
- Rufe's "Ain't no sheriff tonight, boys!" after I'd let him off: the room learned I was soft.
- Sleeping in the jail worked and saved cleanly.

## Top three to fix

1. **Make the theft seen and the arrest clear.** Let the player see or hear who took what (the victim noticing,
   the barkeep naming him), and after the arrest show the choices (take him in / let him go) instead of a second
   G silently releasing him; then the walk to the jail and the watch going back to its owner.
2. **Walking out of buildings.** `walk` can't get from saloon B's bar room to the street, or out of the jail after
   sleeping; several townsfolk were "no way there" from the street at noon.
3. **Let the town talk about it next day.** The people who know (doctor, storekeeper, landlady...) should say
   something when the deputy walks by, and the self-narrating lines ("I took a watch off the rancher, right
   here") should sound like a man talking.
