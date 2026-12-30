# Strangers in town: bandits who ride in and make trouble

Sean, 2026-12-27: "What about bandits that arrive in town and cause trouble", and yes to doing it before "evenings differ" (#2275).
It answers the blind playtest of #2272 (`docs/playtests/long-run/blind-deputy.md`): Sunday to Friday empty, and guns that cost nothing.
It is a small first piece of #1769 (robberies seen from the lawman's side); the planned robbery, the getaway and the posse stay there.
Everything below but Sean's words is PROPOSED.

## Goal

On some weekdays two or three rough men ride into Salt Creek. Nobody says they're enemies. They drink, they lean on people, and left
alone they get worse. What you do about it is yours, and the town remembers it.

## Who they are

Plain men with a light card each (CANON P25: a name, where he's from, a line of who he is), not the Colters or the Baron's men, so no
story mission is touched by what happens to them. Bodies: men already in the game with another hat, shirt and coat; no new man is made and
nothing is paid for. One leads, one's a hothead, one's green: that decides who starts it and who breaks first.

## A visit

1. **The day.** Drawn from the town's `run_seed` and the day: at most one visit a week, never a Saturday (payday has its own trouble),
   never while a story act or mission holds the town. Harlan isn't told. Somebody sees them ride in, and it goes round as news.
2. **They drink.** Horses at the rail, the saloon's bar or a table.
3. **They lean.** One step at a time, each a thing people see: won't pay; takes a man's chair or his drink; pesters the saloon girl; a shove;
   a beating; a hold-up or the till; guns out. Each step waits long enough for a deputy to come and do something.
4. **What you can do at each step**: a word (T), stand between, see them out of town (G and walk them), arrest one, draw, fight, or look
   the other way. The leader may back off, laugh or escalate by his own mind and by what he's seen you do.
5. **They go**: run out, bored, paid off, jailed or carried. What they took goes with them.
6. **One of them jailed** and still there after dark: his friends come for him that night.
7. **After.** The town tells it as each man saw it. The doctor judges by what he's heard, as he does now: he's pleased, or it's a man you let be
   beaten. A visit nobody stopped is told too.

## Steps, one session each

1. **A man shot who stays standing is news**, and the badge's `shot` charge sees it (today only a man who goes down counts). Then
   **the visit up to a shove**: they ride in, drink, lean, and go; a word, standing between, seeing them out and arrest all work.
2. **Guns.** The hold-up, the fight in the house, who flees, who gives up, who's hurt; the till and the money followed to the cent; a fine for a
   gun fired in town, now that somebody fires one.
3. **The jailed man's friends**, that night. Then the blind playtest. (Built, #2292.)

## Built from (use these, make no second one)

`OutlawBrain` (`src/bodies/outlaw_brain.gd`: nerve, fear, crew, fleeing, giving up); `TownLife` (the old street's three riders: their day's
agenda is the pattern, but it isn't in the valley); `FarmhouseMission` and the hideout (outlaws made in the valley); `TownHappenings` (the
day's plan, `may_cast`, the quarrels' stages, replies); `TownLaw` (arrest, the jail); `TownManners` (told out, the hold-up); `TownMoney`;
`TownNews`; `TownBadge`; `TownFines`; `Speech`. `docs/PARTS.md` before building anything new, and a row for the visit when it's in.

## Done

- **Played** through the bridge, a Sunday to Friday with a visit in it, each step: the deputy who stops it early, the one who lets it run, and one
  where Harlan never goes near the saloon. All three end differently, and people say so the next day.
- A test for each rule that fails without it; a visit half done survives a save and a load, or is over by morning, whichever is built, said plainly.
- **The bench with them in the saloon**: people inside 4.0 ms, the saloon gate 3.6 (2.83 without them, #2277). If two or three outlaw minds don't fit, bring
  the numbers to Sean; never fake them.
- **The blind playtest** at the end of step 3, "what happened, and was it worth playing?", on weekdays. Passed when the verdict is yes.

## Traps

- No line round `Speech.say`; every line true when it's said, with its `needs`. A stranger isn't a townsman: people don't know his name till
  they've heard it, and the news says "one of them that rode in".
- Many town rules skip a man with `act` in his data (his pocket, the badge's charges, the fines). Decide what a stranger counts as before
  writing him, and grep `has("act")`.
- An `OutlawBrain` may shoot at a townsman or at Harlan sooner than you want: they come as drinkers, and guns come out only at their step.
- Shot news: a mission's gunfight mustn't fill the town with "he was shot" or cost the badge; `had_cause` and `since sworn` still hold.
- A clock jump (`time`, sleeping) runs the hours late: a visit slept through must still have happened, and be told.
