# Playtest 2026-12-10: the first night at the New Occidental (the loudmouth's bit, the card table)

Played in the valley world (`--world=valley`), **headless**: the drawn game crashed twice (see What broke),
so there are no screenshots. Everything below is from the game's own words and readouts.

## What I did

- Set the clock to 20:18 and `walk saloon_room`. It took me straight to the bar in one go (23 m, no
  waypoints needed). Twelve people in: barkeep, miner and the Mexican rancher at my end of the bar; the
  loudmouth (Rufe Mapes), storekeeper, liveryman, saloon girl and town drunk further down; Earl and the
  drifter at the card table; fiddler and pianist at the back.
- Watched for about four minutes. The room talked the whole time, three groups, and the talk is very good:
  the miner who has watched Earl deal for three years and never caught him; the liveryman and storekeeper
  arguing who stands the round; the pianist and fiddler bickering over G and A; the undertaker walked in,
  was hailed ("Look what the wind blew in"), and talked black walnut coffins nobody buys.
- Before the bit, Rufe needled the rancher ("Hey, Mexican! What's wool fetching?"); the rancher answered
  cold: "Twenty-two cents. My name is Gallegos, Mr. Mapes." The barkeep said "Rufe." sharp. Good, small,
  real.
- **The bit**, about 20:40 game time: Rufe: "Hold up that piano. Hold it, I said." Music stopped. Every
  person in the room turned to him (`read room` lists nine "heed"). He told a story about driving freight
  mules; the room laughed together, and the barkeep capped it: "You still owe me four bits. Tell that
  one." Then: "Sheriff's laid up at Doc's with a ball in his belly. First night in four years a man can
  spit on the boardwalk free..." It feels like a real saloon: a loud man takes the floor and the room is
  his.
- **Drawing on the room** mid-bit (`weapon revolver`, not aimed at anyone): the bit died at once. Within
  the same instant: barkeep "Hey now. There's no call for that", Earl "Put that away, mister", the fiddler
  "Easy with that iron", and Rufe "Don't shoot! I got a family!", then "Put that up or get out." Rufe put
  his hands up, the pianist cowered, the room went from lively to hushed. I holstered: Rufe begged
  "Please, mister...", and it took about a minute for the talk to come back. The bit never resumed.
- **The card table:** walked over (two waypoints), "E: sit down" showed, Earl said "Watching won't win you
  anything, mister. Sit." I pressed E: seated, 20 chips bought for $1, "You're in from the next hand". Dealt
  in 19 s later. I was too slow through the bridge and the game checked, then folded for me on its timer
  ("Nod to call, shake to fold: 3 s left").
- 46 s after I sat, a man named Cody came in: "Earl, you cheating son of a bitch!" A stranger next to me:
  "Don't move, friend. Whatever happens next, you sit still." Earl went down with his chair (it broke), Cody
  said "Ain't no law left in this valley to save you now, Earl", shot him in the chest (the ball passed 1.8 m
  from me) and left. The room scattered, cowered or ran. The barkeep: "He's breathing. Harlan. You. Get
  him up to Doc's." with the prompt "E by him: take him up." I stopped there.

## What broke

- **The drawn game crashed twice** within seconds of moving: once on `walk saloon_room` straight after
  `time 20.3`, once on `goto saloon`. Both times a crash (signal 11) inside the software renderer's shader
  compiler (LLVM). Headless ran fine for the whole session.
- **The clock doesn't run under the bridge** until `clock on`: after `time 20.3` it stayed at 20:18 for
  three minutes. With it on, it ran fast (20:18 to 21:43 in about two and a half minutes).
- **Rufe says two things at once** when the gun comes out: "Don't shoot! I got a family!" and "Heard
  worse in Leadville and paid for it." in the same instant. The second is a bit line; it should have been
  cut.
- Five people speak in the same instant when the gun comes out. In the game that's a wall of voices.

## What was flat or confusing

- **Not everyone stops for the bit.** While Rufe held the room, Earl and the drifter kept dealing aloud
  ("Same game, gents", "A pair of eights. Read 'em."), the liveryman and storekeeper kept up their own talk
  about a door code. Everyone "heeded", but you hear the card game right through the story.
- **Who reacts to the bit is hard to tell** except by the laugh: all nine laugh within half a second, as one.
  A few slower or quieter (the rancher, who Rufe just insulted, laughing along is odd) would read better.
- **The card hand gave me almost no time.** The bet timer is short; the game decided for me twice. A player
  at a keyboard is fine, but a player looking round the room would lose his hand.
- **The card game lasted under a minute** before the shooting ended it. I never played a hand. If sitting
  down is what starts Cody's scene, it comes too soon: let the player win or lose one hand first.
- After the shooting: the barkeep's first line is "Jesus, Cody, my chair!" (darkly funny, fits), but the
  rancher's "Damn fool, whoever it was" makes no sense: everyone saw Cody. The saloon girl's "Well. That's
  my supper ruined" is good.

## What was fun

- The overheard talk. Specific, period, funny, sad (the miner's "One more year, I told her"). It is the best
  thing in the room.
- Rufe and Gallegos: a slur and a cold correction, with the barkeep shutting it down in one word.
- The bit itself: the music stopping, the room turning, the shared laugh, the barkeep's comeback.
- The gun: the whole room reacting in one breath, the loudmouth's swagger gone to "Please, mister...".
- The stranger's "Whatever happens next, you sit still" before Cody fires: real menace.

## The top three things to fix

1. The drawn game crashes in the software renderer on entering the saloon at night (twice out of two).
2. The card game is cut off by Cody's scene within a minute of sitting, before the player can play a
   hand; and the bet timer is very short.
3. The bit isn't a hush for the whole room: the card table and side talk carry on over it, and a stray bit
   line plays after the gun is out.
