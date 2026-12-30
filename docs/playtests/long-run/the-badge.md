# The badge (2026-12-24, #2231 step 1, the doctor)

Dev bridge, headless, `--world=valley --try=fps --try=brawl --no-murder`, badge on (`lr_badge`). Saturday to Thursday,
with a sleep and `load slot1` between the days that matter. Nothing was drawn.

## What happened

**Saturday, 18:50.** The miner covered up and backed out of it, and a second later I knocked him cold. The barkeep put
me out. Nobody told the doctor that evening.

**Sunday, 08:00, after the sleep and the load.** It had reached him in the night. I stood in the street and he came
out of his round, sixty-odd metres down the street and across to me: "There was no fight left in the miner, and you went on
hitting. That isn't what the badge is for." "I'll have that badge if I hear it again." Then he went back to his day.

**Monday and Tuesday.** The word still stood after another sleep and load, and he'd nothing to add to it. Tuesday evening,
the barkeep's ban over, I did the same to the same man.

**Wednesday, 09:00, after the sleep and the load.** Out he came again: "I told you how it would be. I'll have that badge."
The screen: "The doctor has the badge. You're no deputy now." "I'm sheriff till the commissioners name one. I'll do it
without a deputy." That evening the drifter in the bar: "Doc's had the badge back. There's no deputy now. Doc told me."

**Thursday, after the sleep and the load.** No badge, and the barkeep has it from the landlady.

## What broke, and is fixed

1. **The beating didn't count.** A man hit again after he'd backed out starts a new fight, square and willing, and that hid
   that he'd quit. He's quit now until he swings or grabs, for `quit_keeps_s` (30 s).
2. **"Now it's the miner."**, when it was the miner the first time too. The same man again has his own line. (Tested, not
   played again.)

## Not known

- **Only the beating was played.** The killing, the shooting, the shooter let go, the drink and the cards are tested
  from the doctor's news, not played.
- Whether a man shot dead should get a word first, as he does now. Which deeds count, and the second time for drink and
  cards, are PROPOSED (`config/badge.json`).
- By day the men on the street walked out of reach of my fists three times running; both beatings were in the bar.
- How it's won back: a later call of Sean's. Nothing gives it back today.
