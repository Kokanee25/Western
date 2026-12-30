# Barred for days (2026-12-24, #2231 step 1, the bar)

Dev bridge, headless, `--world=valley --try=fps --try=brawl --no-murder`, badge on. Payday Saturday, a sleep and
`load slot1`, then Sunday evening. Nothing was drawn. Played once; the fixes below are tested, not played again.

## What happened

**Saturday, 20:30.** One haymaker put the miner on the boards. "He's down, damn you! Get out of my place. Out!" Nine
shoves and I was in the street.

**Sunday, 19:30, after the sleep and the load.** At the bar the screen said "Barred till Tuesday · G: a round for them
(80 cents)". I asked for a whiskey all the same: "I don't pour for you. Come back Tuesday." I stood the eight of them a
round, none of it mine, and a day came off. Another round, and the barkeep: "That'll do. You can drink here. Drink, I
said." The whiskey was fifteen cents. $3.40 had gone to $1.65, and Tuesday had come on Sunday.

## What broke, and is fixed

1. **He told me twice**: refused at the bar, then half a second later "Tuesday. Till then, find another room."
2. **His word on the first round was never said**: the line asked for more than a day left to run, and there was one.
3. **Let back in, he had two more goes at me at once**: "You here to drink tonight, or to fight?" and "Keep your hands
   down tonight." The line that lets you in is that day's word on it now, and two rows with one line say it once.

4. **"On the house. Just the one, mind."**, seconds after he'd let me back in (found by the test, not the play): two
   rounds make him warm to you. No glass on the house the day you buy your way back.

Found on the way, before the play: a man who went down after you'd been told out for hitting him cost only that night.

## Not known

- Whether three days is right, and a round a day (`barred_days`, `barred_off` in `config/manners.json`: PROPOSED). Two
  rounds back to back cleared it for $1.60, which may be cheap.
- **Nowhere else to drink.** The brief sends a barred man to the other saloon; the Railroad Saloon isn't on its lot
  (`spec_waits` in `config/valley.json`) and has no barkeep.
