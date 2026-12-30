# Free roam's depth: reasons to act in the room that works (#2231)

**Why.** The long run (#2206) ended with one blind playtest of a free-roam evening: **partly worth playing**
(`docs/playtests/long-run/blind-evening.md`). The talk held it; what it did back did not: trouble was cheap,
nothing heard could be used, nothing carried to the next day, the deputy had no work of his own, and a fresh
game was the same evening word for word. This brief is the answer: five steps, each one more reason to act in
the saloon and street we have, none of them a new place. They build DESIGN.md's pillars as decided (§2
"consequences that stay", "everything you do gets an answer"; §9 grudges, debts and gratitude that stick).

**Lane:** gameplay. **Order:** #2230 first (trouble has a price: the floor the rest stands on), then steps 1
to 4 below; step 5 is an afternoon and goes in wherever there's room. One session a step, small PRs, each fix
played through the dev bridge before its PR (`docs/playtests/long-run/README.md`), a play-log entry a step.

## Sean's calls (2026-12-24)

- **Who takes the badge: the doctor**, because he is the acting sheriff (`docs/briefs/townsfolk.md`, C12 a).
- **Fists can put you on the floor.** A lost fight is a loss, not only a lost argument.
- **Prices and wages come from published 1882 figures** (settles that part of DESIGN.md §13's economy
  question). Each figure's source goes in the data file's `_doc`, and in `CREDITS.md` if it's licensed.
- **The deputy's job needs its list**: below.

## The steps

| # | Step | Built on (in the game today) | What's added |
| --- | --- | --- | --- |
| 1 | **Ways to lose** | `TownManners` (warned, told out, `barred`, `put_out`, the dearer drink); waking at the doctor's (§3); `src/try/brawl/` | Barred lasts days and is saved. Fists put you down: you wake on the floor or the walk, your purse lighter. The doctor warns you, then takes the badge (below) |
| 2 | **What you overhear, you can use** | `Overheard` (what you stood and heard), the notebook, each line's `needs`, the suggested replies | A Speech source `heard` ("Harlan heard this line"): replies that open only once you've heard the thing; the replies written |
| 3 | **Tomorrow remembers tonight** | `TownHappenings`' day plan (`due`), `TownMoney`'s debts, `TownNews`, regard, the save | A deed leaves an entry in a later day's plan: the man you laid out comes back with a friend, the debt is asked again with you named in it, the drunk you jailed wants his breakfast |
| 4 | **The deputy's job** | `TownLaw` (arrest, the jail, let go, the drunk tank, looking the other way), the asks (#2206 piece 3), wages on payday | Your own wage, a round, the cell's morning, the morning's word with the doctor; then papers, fees and fines (the list below) |
| 4b | **Strangers in town** (Sean, 2026-12-27: before step 5) | `OutlawBrain`, `TownHappenings`, `TownLaw` | Bandits ride in on a weekday and make trouble: `docs/briefs/strangers-in-town.md`, in three steps |
| 5 | **Evenings differ** | the seeded plan and deals | Seeded by the day and the save, not by the start: a fresh game is another evening |

### 1. Ways to lose

- **Barred**: for a man laid out, `barred_days` (data), saved; the barkeep's "You're not drinking here" is true
  each of those days; a round bought for the house or the damage paid shortens it. The other saloon is where a
  barred man drinks.
- **Put down by fists** (Sean: yes): blows to Harlan's head add up in a fight (a dial; the foe's 40 J can't do
  it alone today). Down, he wakes where he fell or put out on the walk, `TownMoney` lighter by what the man
  took, and the room saying so next day. Inside the brawl's own rules, in gameplay's port (`src/try/brawl/`);
  anything that needs ChatGPT's source is a note for Sean, not a guess.
- **The badge** (Sean: the doctor takes it). **For what is PROPOSED, the doctor's to judge from the news he has
  heard** (`TownNews` by who heard it, #1428): a townsman killed or maimed without cause; a man beaten after
  he'd quit; a shooter let go; fines kept; drunk on duty or caught cheating, the second time. A word first
  ("I'll have that badge if I hear it again."), then the badge; `nolaw.deputy` goes false and every line that
  needs it stops being said. How it's won back is a later call of Sean's.
- **Done:** each loss can be reached in play, is true the next day after a sleep and a load, and has a test.

### 2. What you overhear, you can use

**Done 2026-12-25 (#2248):** `TownReplies`, `config/replies.json`; played in `docs/playtests/long-run/overheard-used.md`.

- A Speech source `heard` (key or prefix of a line Harlan stood and heard: `Overheard`'s own record, saved).
- First uses, all from talk already in the script: the four dollars (press the section hand: "She means to
  have it by half past eight."); the $118 (tell the wagonwright where the shift boss drinks); "hold eight
  back" for Pueblo (the saloon woman knows you know); the bread off the livery's feed bin (a theft to look at).
- No typing and no AI (§9, #2095): these are suggested replies with a condition, nothing more.
- **Done:** four things heard open four replies; each reply changes what its hearer does (a happening, a
  regard deed, a debt), not only what he says; a reply never shows before its line was heard (test).

### 3. Tomorrow remembers tonight

**Done 2026-12-25 (#2256):** `TownTomorrow`, `config/tomorrow.json`; played in `docs/playtests/long-run/tomorrow.md`.

- `TownHappenings.plan(day)` reads yesterday's deeds (`TownNews` records, `TownMoney` debts, regard) and adds
  `due` entries with a `book` of who and why: the same way payday's debts are planned today.
- First three: the man you laid out (he and a friend, the next evening you're both in the room); the debt you
  stepped into (asked again next payday, with what you did said); the man in the cell (the morning below).
- **Done:** play Saturday, sleep, play Sunday: each of the three comes without being asked for, says what
  happened truly, and survives a save and load.

### 4. The deputy's job

**Done 2026-12-27.** The first PR (#2259): `TownDeputy`, `config/deputy.json`; played in `docs/playtests/long-run/deputys-job.md`.
The second (#2272): `TownPapers` and `TownFines`; played in `docs/playtests/long-run/papers-and-fines.md`, with the blind playtest
`blind-deputy.md`. Each figure's source is in the data's `_doc`.
**The blind verdict was not yet a yes:** partly for the dutiful one (Saturday a real evening's work, Sunday to Friday empty), yes for the
bad one's lies, no for his violence. The hold-up costs the badge now (fixed after). **Left:**
a man shot who stays standing is no news to anyone, and the days between paydays have little for a deputy to do: both go to step 4b,
before step 5 (Sean, 2026-12-27). The smaller things are in `blind-deputy.md`.

The list is the next section. First PR: the wage, the round, the cell's morning and the morning's word with
the doctor. Second: papers, fees and fines. The town's chores go last and only if they're fun.

### 5. Evenings differ

The first deal and the first overheard exchanges are the same in every fresh game (blind report, 6.11): the
seeds come from the start. Seed the day's plan, the deals and the talk's order from the day and a seed kept in
the save. **Done:** two fresh games' first hour differ; one save loaded twice does not (determinism holds).

## The deputy's job: the list

What a town's deputy did in the 1880s, as far as general histories give it; **every row's basis is to be checked
against a published source before it's built** (candidates below) and the source put in the data's `_doc`.
"Today" is what the game has now.

| Duty | What it is in play | Today | To build |
| --- | --- | --- | --- |
| **Keep the peace in the saloons** | part a fight, stand a man down, see a drunk out | yes (`TownLaw`, the asks, stepping between) | the threat kept (#2230) |
| **The drunk tank** | walk a drunk to the cell to sleep it off | yes, with his breakfast and his word in the morning (step 3) | |
| **Arrest, the cell, letting go** | G on a man who's given up; the jail's door | yes | the cell as a place with a count, who's in and since when |
| **The night round** | walk Main Street after dark, try the shut doors (the store, the bank), a light where none should be | yes (#2259): three doors, a door left open, a lamp left burning | a man asleep on the walk |
| **The cell's morning** | feed who's in (a plate from the hotel, on the county), let the sober go, hold the rest for the acting sheriff | yes (#2256, #2259) | |
| **The morning's word with the doctor** | tell the acting sheriff the night; he has heard his own version | yes (#2259) | |
| **Debts and papers** | asked to make a man pay; a summons or an attachment served on him | yes (#2272): the $118 first, then the debts owing | an attachment (his goods held) |
| **Fines** | a fine for a fight or a gun fired in town, paid to you, turned in or kept | yes for a fight (#2272): $3, the county's book, and what's said if you keep it | a gun fired in town, once a townsman fires one |
| **Licence and other fees** | the saloon's and the card table's fee, collected on a set day | the card table's (#2272): $5 a month, the first of it | the saloon's own is a yearly sum paid in to the treasurer: not the deputy's |
| **A body found** | send for the doctor (the coroner), keep people off it, the undertaker after | the doctor fetched for the hurt | the dead: who's sent for, who's kept back |
| **Things missing** | a theft told to you (the bread off the feed bin), a pickpocket, a strayed horse | a thief can be arrested | a report you can follow by what you've heard (step 2) |
| **The pay** | the mine's pay comes in on Saturday; you're asked to stand by it | payday itself | the ask, and what's lost if you're at cards instead |
| **Strangers** | who rode in today and where he's staying; a notice that came by the post | no | step 4b (Sean, 2026-12-27): `strangers-in-town.md` |
| **Fire** | raise the alarm, start the bucket line | fire spreads and is put out with water | the alarm as the deputy's to raise |
| **A gun rule in town** | whether Salt Creek has one (guns left at the bar) | "Put that up or get out" | **Sean's call later**: a town ordinance or none |
| **The town's chores** | the street lamps, a dead dog in the road, a loose plank in the walk | no | last; only if they're funny |
| **Your wage** | so much a month and so much an arrest or a paper served, paid by the doctor | yes (#2259, #2272): $75 a month, $2 an arrest, $1 a paper | |

**Sources to check (candidates, not yet read):** the town ordinances of the Kansas cattle towns and Tombstone's
of 1881 (duties of the marshal and his deputies, fines, the fees for arrests and papers); the US Bureau of
Labor Statistics' *History of Wages in the United States from Colonial Times to 1928* (Bulletin 604) for wages;
the Montgomery Ward catalogues of the 1870s and 1880s for prices; all on archive.org or loc.gov, which sessions
can reach. Framing numbers come from references, not from Sean or from memory (CLAUDE.md).

## What done looks like, and how it's judged

- Each step: its own "Done" above, a test for each rule that fails without it, the frame budget held (people
  4.0 ms; the saloon gate 3.6: bench before each PR), a play-log entry.
- The whole: **one blind playtest at the end of step 4**, the same question as #2206's ("what happened, and
  was it worth playing?"), played as the bad deputy and as the dutiful one. Passed when the verdict is yes,
  trouble cost something both nights, and the deputy had work he could do.
- Not judged headless, and so Sean's: how a lost fight feels, how the doctor's warning reads, whether the round
  is a pleasure or a chore.

## Traps

- No line round `Speech.say`; every new line with its `needs` and tier, true when said (#2056).
- `src/people/town_news.gd` and `sight.gd` are held by PRs #2182 and #2208 until they merge; the badge's
  judgement waits on the news being right (#1428).
- Performance never fakes the game. The gameplay lane file is at its ceiling: detail goes here and in the
  play log.
- One valley game at a time; `test_card_game` and `test_no_law_murder` before any push that changes what
  people say or where they stand.
