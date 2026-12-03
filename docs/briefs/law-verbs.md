# The law's verbs (#1433)

**Done** (2026-12-03, merge 5): every verb answered in the social lab (20 seeds x 1000 days, the table in merge 5's
PR) and on the answers bench (`experiments/answers/README.md`, "Step 5"). What's next for the law is Sean's call.

Sean, 2026-12-01 (#1431, B; #1429): into the slice, before any lines are written: **an arrest that gets an
answer** (news, regard, witnesses' lines), **the jail**, **the drunk tank** (Sarge sobering up fits), **let go**
and **look the other way**. After the slice: help a man, cheat at cards, leads in exchanges, a townsman's funeral.

## Goal

DESIGN §2 pillar 6 (everything you do gets an answer) for the deputy's own work. Today `Events.person_arrested`
has no listener among the town's minds (the social lab: 202 arrests with men by, 0 answered), an arrested man
follows with nowhere to go, the drunk tank is Sarge alone, and the town expects nothing of the deputy, so his not
acting can't be read. DESIGN §10 "the law as a real process": clean arrests rewarded over a body count.

## The part: `TownLaw` (`src/people/town_law.gd`)

One small part the valley's folk own (`folk.law`, beside `news`, `regard`, `barks`, `drunk`), the town's side of
every law verb. It never needs a body to work out an answer: who saw it comes from TownRegard's `saw_harlan`
(Senses' `sees`, which the lab's tokens answer), the news from a TownNews door (`law(verb, ...)`, as
`table`/`bar`/`night` are), the lines from `ValleyFolk.bark_for`. So the social lab runs it unchanged.

Scenes keep their own (the trap): an arrest whose man is a scene's (`SceneHold.answers_for(&"arrest", man)`) or an
act's (`TownNews._is_story`: Cody, Kett, the stranger) is left to the scene: No Law's and No Justice's arrests and
`nojustice.jail` go their own way; their facts aren't renamed.

## The verbs and how the town answers

| Verb | How it's done | News (kind, size) | Regard deed (dials `regard.deeds`) | Lines |
|---|---|---|---|---|
| **Arrest** | G within 3 m of a man who's given up (PlayerWounds._arrest, OutlawBrain.arrest) | `arrest`, who Harlan, whom the man; 0.6 (spreads overnight) when the town holds him the shooter of a man, else 0.35 (told only) | `arrest_shooter` (respect, trust up) / `arrest` (a townsman or a man of no account: respect a little, liking down for the man's friends later) | `react.arrest[.shooter]` (two nearest calm witnesses), `news.arrest[.you\|.nobody][.shooter]` |
| **The jail** | the arrested man walked to the jail's door (TownDrunk._lead_step's way, his `follow`), in at `jail_in_m` | `jailed` (the same record grows: "and put him in the cell") | `jailed` | `react.jailed` |
| **Let go** | G or E at the cell door (or at the bound man): his hands freed, he walks off to his day or out of town | `let_go`, 0.35 | `let_go` (by whom: a shooter let go costs trust; a townsman let go is liked) | `react.let_go`, his own word |
| **Drunk tank** | any man drunk past `cut_off` (BarService/PlayerDrink) or a townsman in his drink hours, walked in like Sarge: sleeps it off till `sober_h` | `bar` `jailed_drunk` (as `jailed_sarge`) | `jailed_drunk` (respect, trust a little; the man himself liking down) | his `jibe.jail`-like line, a hearer's |
| **Look the other way** | a crime the town expects answered (first: a townsmen's fight, a TownNews record with a townsman the actor) with the deputy seen by within `look_m`, who doesn't act (arrest, shout, step between) in `look_s` | `looked_away`, 0.35, the wronged man holds it | `looked_away` (respect, trust down; the wronged man `to_him`) | `react.looked_away` |

Sarge's answers running dry (#1429): an answer with no line left still moves regard (`took_it`/`shook_off`/
`stood_sarge`/`let_go`) so the street keeps it, and the news carries the day's first; the lines themselves wait
for the cards and the lab's rerun.

**Lines are PROPOSED stand-ins**, one or two each, marked so in the script's `trigger`: the writing waits for the
character cards (#1434) and the lab's rerun. Numbers are PROPOSED too.

## Merges (each its own PR; stop at the end of each, hand over on #1433)

1. **Arrest answered:** TownLaw, `TownNews.law`, the `arrest` record and its lines, the regard deeds, `react.arrest`
   (TownBarks `law` condition: shooter / townsman), the lab's arrest answered, `test_town_law.gd`, the bench.
2. **The jail:** a cell spot in the jail (`config/valley_folk.json` `jail.cell`), the bound man walked in, kept on
   the book (`kept`: id -> {since, why}) till released, saved in the folk's save; **let go** at the cell door.
3. **The drunk tank:** TownDrunk's `_in_jail` generalised into TownLaw (a man, a reason, a sober hour), Sarge's way
   kept (his facts, news and regard unchanged); any man past the line.
4. **Look the other way:** the townsmen's fight as a TownNews record (`fight`, who a townsman), the deputy's window,
   `looked_away`.
5. **The lab:** each verb from `missing` to its door; the fight incident gets the news; `KNOWN` drops
   `verb_unanswered`; the 20 x 1000 run and its verb table in the PR.

## What done looks like and how it's judged

- **The social lab** (`python3 experiments/social_lab/run.py --days=1000 --seeds=1-20`, ~8 min): each of arrest,
  jail, drunk tank, let go and look away answered whenever men are by (no `verb_unanswered`), none `missing`; the
  fight incident has news; no new rule broken (`regard_wrong_way` holds against each new dial).
- **Tests** per system, the existing patterns: `test_town_law.gd` (bodiless: a record, its size, who holds it, the
  `.nobody` line after `_go_wrong`, regard by whom, scenes skipped), `test_town_barks` (the `law` condition),
  `test_town_drunk` (Sarge unchanged), `test_social_lab` (`KNOWN`).
- **The bench** `experiments/answers/`: the new verbs in its table (what each answered in the valley, with bodies).
- Not judged on screen here: the playtest and Sean's play come with the slice's build.

## Sean's calls (defaults until he says; a `waiting on Sean` issue when one blocks)

- **Who resists:** today only a man who's given up can be arrested (no detain). Default: unchanged.
- **How long a cell holds:** default, an arrested man till let go (the Marshal is a card); a drunk till `sober_h` (09:00).
- **What's a crime:** default, a townsmen's fight first; a theft and a drunk making trouble later if the lab shows
  them often enough to matter.
