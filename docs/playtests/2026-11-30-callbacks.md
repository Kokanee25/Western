# Playtest 2026-11-30: the opening, played for callbacks

Valley world, mission `sheriff`. One path: nod to the sheriff, pack his wound, take him in on his
horse; sit at the card table through the night; shake my head at the oath; the funeral.

**No screenshots.** The drawn game (`playtest.py start`) crashed twice within a minute of my first
walk, both times in the software graphics driver (signal 11 while compiling a shader; logs kept as
`build/pt_crash1_godot.log` and `build/pt_crash2_godot.log`). I played the rest headless, by the
words alone.

## Did anyone seem to know what you had done earlier, and who?

Yes, several, and nearly all of it fitted.

- **Sheriff, on the road** (after I nodded and pressed his wound): "Thank God. It won't quit
  bleeding. Press on it. Hard." ... "That'll hold. My horse is yonder." He answered my nod and the
  packing as they happened. Fitted.
- **Doctor, at his steps:** "Somebody packed that wound, and packed it right. That's bought him some
  hours. Come back tonight." He knew about the packing. Fitted well. (He says "somebody", though
  I was standing there leading the horse.)
- **The stranger, at the card table:** "Evening. Harlan, isn't it?" ... "They tell me it was you
  brought the sheriff in. Carried him the best part of four miles. That's a deal of trouble to go
  to." He knew I brought the sheriff in. Fitted, and chilling, given the sheriff's "soft-spoken
  man" who "called me friend". But I didn't carry him: I led his horse, about seven minutes on
  foot. "Carried" and "four miles" don't match what I did.
- **Barkeep, after Cody shot Earl:** "He's breathing. Harlan. You. Get him up to Doc's." He knew me
  by name and picked me (I'd brought in the sheriff that morning, so it fits). He didn't say why.
  I stayed sat and he said "Go on! He can't lie there." Nobody remarked on me refusing afterwards.
- **Runner, next morning:** "Harlan! Doc's asking for you. Says the sheriff's sinking." Knows I'm
  the man the sheriff wants. Fitted.
- **Doctor, morning:** "The sheriff's not been told about Earl. Don't you tell him." Knows I was
  there for Earl's shooting. Fitted.
- **The sheriff's wife:** "Were you with him?" then "He said it was you that brought him. I'm
  obliged to you, Mr. Harlan." Knew about the road. Fitted, though her question never waited for an
  answer.
- **The dying sheriff, at the oath:** I shook my head at "Will you take it?" He said "That ain't
  how it's done, son. ... Doc. Pin it on him." and I got the badge and his pistol anyway. He heard
  the shake, but it changed nothing. It reads as a dying man's stubbornness, which is good, but
  later nobody (the doctor, the funeral) knew or cared that I had refused.
- **Doctor, after the death:** "Keep the badge on." Knows I wear it. Nothing about my refusal.
- **At the funeral:** the preacher, the loudmouth ("He fined me twice"), the barkeep ("he'd leave the
  dime") and the Baron (to the widow) all spoke of the sheriff. **Nobody spoke to me or about me**:
  not the road, not the table, not the oath. The widow, who had thanked me, said nothing to me.
- **Card table (Earl, the drifter):** only card talk; nothing of what I'd done.

## What I did

Walked (ran) 350 m up the road at dawn to the wounded sheriff. He asked "You going to help me or
not?"; I nodded. Pressed his wound for 8 s (bleeding 2.3 down to 0.7): "Packed and bound." Found
his horse (the `sheriffs_horse` place) and pressed E; he went over the saddle and the game led us
into town. The doctor took him in.

Set the clock to 21:30, walked into the saloon and sat at the card table. Folded one hand. The
stranger sat by me and talked. Around 22:15 Cody called Earl a cheat; the stranger said "Don't
move, friend. Whatever happens next, you sit still." Cody knocked Earl off his chair and shot him in
the chest. Earl lived. The barkeep told me to take Earl to Doc's; I stayed sat.

Next morning (`moment sheriff_dies`), a runner fetched me. I got into the doctor's, eventually found
the sick room, heard the sheriff's last words, shook my head at the oath, got the badge and his gun
anyway. He died.

Funeral (`moment funeral`): walked up the hill, but couldn't get past the cemetery's picket fence
(stopped at about 12 m from the grave). Heard the service from there.

## What broke

- **The drawn game crashed twice**, both times during my first long walk (software graphics driver,
  signal 11). Headless was steady for the whole run.
- **`shove` by the horse did nothing** ("you shoved at nothing: a miss") three times, facing the
  horse from about 1 m. `key E` worked first time.
- When I pressed E at the horse, the screen said **"Not now: there's something here to see
  through."** and, at the same instant, "You get him up across his saddle...". Two contradictory
  messages.
- After arriving in town the screen said **"(Enter: start again)"**, like a game-over, though the
  game went on.
- **The day-one sheriff and a second doctor stayed standing at the doctor's steps** the next
  morning, while the dying sheriff and the doctor were inside. `walk sheriff` led me to the one
  outside. Two of each man in the street at once.
- **Getting into the sick room was a maze:** `walk dying_sheriff`, `walk wife` and `walk` to points
  by the cot all stopped short at walls in the front room. I got there only by walking to exact
  points through a doorway by hand. "Follow him in" didn't help: the doctor I could see was the
  one outside.
- **The cemetery's fence stopped me** at about (-94.7, -185.6). `walk cemetery`, `walk vp_cemetery`,
  `walk wife` and points inside all stopped at the same spot. I couldn't reach the grave.
- **Asking the funeral's state (`moment funeral`) seemed to start it again**: the whole service,
  "Amen" and the eulogies played a second time. The same happened with `moment sheriff_dies`: the
  runner and the doctor's lines repeated. (May be the bridge, not the game, but a player could hear
  it.) Its readout also kept saying `done: false` and the sheriff `alive` after he died.

## What was flat or confusing

- After Cody shot Earl in front of everyone, the saloon girl and the rancher said **"A man went down
  by the saloon. I never saw what took him."** and later "Who was it? Anybody see?" They were in
  the room and Cody announced it. Wrong lines for people who saw it.
- The wife's "Were you with him?" is a question with no time to answer.
- Shaking my head at the oath had no effect on anything I could see afterwards.
- The funeral didn't wait for me: the preacher started while I was still walking up.
- Nobody at the funeral looked at or spoke to the man wearing the dead sheriff's badge.

## What was fun

- The road: "Stranger on a bald-faced sorrel. Rode up easy. Called me friend and shot me." Then at
  the table a soft-spoken stranger who knows my name and what I did. Real menace.
- "Don't move, friend. Whatever happens next, you sit still." right before the shooting.
- The barkeep's "Jesus, Cody, my chair!" and "Somebody ought to fetch the... hell. Ain't nobody left
  to fetch." Grim and funny, in the right tone.
- The dying sheriff overriding my refusal ("That ain't how it's done, son") and "She pulls a hair to
  the left."
- The eulogies: "He fined me twice, and I'll own I had it coming both times." The Baron making an
  offer for the widow's land at the graveside.
- The doctor noticing the wound was packed right.

## The top three things to fix

1. **Reaching people and places:** the cemetery fence keeps you from the grave, and the doctor's
   sick room is hard to find. Plus the duplicate sheriff and doctor standing outside the doctor's
   next morning.
2. **Witnesses who saw the shooting talk as if they hadn't** ("I never saw what took him", "Who was
   it?"). And the stranger says I "carried" the sheriff "four miles" when I led his horse a short way.
3. **Callbacks stop after the morning:** nobody at the funeral, and nobody after the oath, shows
   any memory of my refusing the badge, my staying sat while Earl lay shot, or my bringing the
   sheriff in. Also the horse: `shove` doesn't work there, and "Not now" shows alongside success.
