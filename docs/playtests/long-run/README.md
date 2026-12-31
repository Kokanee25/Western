# The long run's play log (#2206)

One long session on free roam: an evening in town played over and over through the dev bridge, fixing what
breaks, then what bores. An entry an evening: what happened, what broke, what was dull, and whether a story
came out that nobody scripted. The fixes are in the PRs each entry names.

**How an evening is played.** The valley, headless, with `try brawl` and `try fps` on, no murder and no
missions (the bridge's start):

```sh
python3 tools/bridge.py start --headless --wait=600 --game-args=--world=valley,--try=fps,--try=brawl,--no-murder
python3 tools/bridge.py "time 18.6" "clock on" "goto horse_town" "walk saloon_room" "drink bar" ...
python3 tools/bridge.py "lr_evening"     # the evening at a glance (experiments/long_run/bridge.gd)
```

What the player can read comes from `read screen N`; what the town knows from `read news` and `hp_town`;
why something happened from `lr_eval EXPR` (the running game's own values). Headless draws nothing: what a
thing looks like is said only where a drawn run or a clip was made, and each entry says which.

| Evening | Day | What it was | Entry |
| --- | --- | --- | --- |
| 1 | Sat 24 June (payday) | A first look: the bar, cards, a fight I watched, one I started, a man carried to the doctor's shut door | `evening-01.md` |
| 2, 3 | Sat 24 June (payday) | The fight you start: a thief arrested and lost, a man laid out and the doctor fetched; then the same with the house answering (warned, told out, shoved to the door) | `evening-02.md` |
| 4 | Sat 24 June (payday) | Asked for help: the barkeep and a drunk who won't go, twice (refused by accident; walked to the jail) | `evening-04.md` |
| 5 | Sat 24 June (payday) | The brawl: thirty fights by a harness, measured; a fight now ends, the counter lands, a haymaker can be read | `brawl.md` |
| 6 | Sat 24 June (payday) | Payday: nine more men at the tables, their talk, wages, a debt asked for and "Pay the man." | `evening-06.md` |
| 7 to 9 | Sat 24 June (payday) | The nine speak to you; an appointment made at seven and kept at half past eight; a quarrel that died where I stood, a broken back from standing still, lines printed over each other | `evening-07.md` |
| Blind | Sat 24 June (payday), twice | **The one blind playtest at the end**: a fresh agent, the build, "what happened, and was it worth playing?". Verdict: partly. The talk held it and a story came out unforced; trouble is cheap, and the deputy was never where he was needed | `blind-evening.md` |
| Losing | Sat 24 and Sun 25 June | A fist fight lost on purpose (#2231): put out on the walk, the purse lighter, and the room saying so the next evening after a sleep and a load | `losing-a-fight.md` |
| Barred | Sat 24 and Sun 25 June | A man laid out, then the next evening after a sleep and a load (#2231): no drink till Tuesday, and two rounds for the room to be let back in | `barred.md` |
| Silences | Sat 24, Sun 25 and Mon 26 June | Three evenings played twice, the new lines off then on (#2233): what people saw, and whether anybody said a word to it | `silences.md` |
| The bad deputy again | Sat 24 June (payday) | The blind evening's trouble played over after its fixes (#2230): laid a man out, drew a gun, held one up; told out and shoved to the street each time, and the hurt man got home | `bad-deputy.md` |
| Dusk and the last hour | Sat 24 and Mon 26 June | Who's on the street from half past six, and what happens in the saloon from half past ten to closing, before and after (#2238) | `dusk-and-last-hour.md` |
| The badge | Sat 24 to Thu 29 June | A man beaten after he'd quit, twice (#2231): the doctor's word on Sunday, the badge gone on Wednesday, each still so after a sleep and a load, and the town saying it | `the-badge.md` |
| What you overhear | Sat 24 and Sun 25 June | Four things heard and said to the man they're for (#2248): a debt paid, a quarrel before the room, a trust lost, a man jailed for bread; the Pueblo line kept through a sleep and a load | `overheard-used.md` |
| Tomorrow | Sat 24, Sun 25 June and Sat 1 July | What you did comes back (#2256): the man laid out and his friend the next evening, the four dollars asked again the next payday, the miner's breakfast in the cell; through a sleep and a load | `tomorrow.md` |
| The deputy's job | Sat 24 to Mon 26 June and Sat 1 July | The round, the doctor's word on it and the wage (#2259), as the deputy who does it and the one who doesn't; through a sleep and a load each time | `deputys-job.md` |
| Papers, fines and the table | Sat 24 June to Mon 3 July | Papers to serve, a fine for a fight and the card table's fee (#2272), as the deputy who turns the money in and the one who keeps it; every cent followed through sleeps, saves and loads | `papers-and-fines.md` |
| The deputy, blind | Sat 24 June to Mon 3 July, twice | A fresh player as the dutiful deputy (partly) and the bad one (yes for the lying, no for the violence) (#2272); what was fixed after, and what waits | `blind-deputy.md` |
| Strangers in town | Sun 25 to Fri 30 June, three times | Two rough men in the saloon on the Wednesday (#2279): never near it, stopped early, and stood there watching; the town and the doctor say so on Thursday | `strangers.md` |
| Strangers in town, step 2 | Sun 25 to Fri 30 June, three times | The beating, the till and guns out (#2286): never near it, stopped early, and stood there till Rufe was shot; the money to the cent | `strangers.md` |
| Strangers in town, step 3 | Wed 28 and Thu 29 June, eight nights | One of them in the jail, and his friend back for him (#2292): stood in the door, asleep in the hotel, let go before dark, handed over, watched; the doctor's word on each | `strangers.md` |
| Strangers in town, played blind | Mon 26 to Fri 30 June, three weeks | `blind-strangers.md`: two rounds, "partly" both (#2292): a killing that cost nothing; the same talk every night |
