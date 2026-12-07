# The answers bench (#1272)

DESIGN §2 pillar 6, "Everything you do gets an answer": the person a verb is done to and the people who
saw it each react at once, in words that match what they saw; it leaves a mark (regard moves, the news
carries it, someone brings it up later). This bench measures that in the valley's saloon (saloon B's
bar room) on an ordinary evening, one verb on a fresh game each.

```sh
python3 experiments/answers/run.py [--only=shove,shot] [--out=DIR]   # ~6 min a verb, headless
python3 experiments/answers/run.py --retable DIR                     # the table again from DIR's JSON
```

Per verb: a fresh game (`tools/bridge.py start --headless --game-args=--world=valley`), the clock to
20:30, 25 s to settle, the player set up by the bar (by the rancher), `ans_snap` (this lab's bridge
command: each man in play, whether his Senses see you, his Reaction, mood, look, regard), the verb,
`ans_watch 3` (each man's first answer within 3 s: a line, a Reaction stage, a look, a mood), `ans_snap`
again; then "later": 60 s in the room, a walk past six of the men, the clock at 24x for 120 s (about a
game day; No Law's murder night comes on its own in it) and every line said after the 3 s. A line counts as
a mention when it speaks of the verb (each verb's `words` in `run.py`).

The columns: **in the room** (men within 10 m), **saw it** (his Senses saw you at the moment, plus the
man it was done to: strict, so men with their backs to you at the bar don't count), **reacted in 3 s**
(of those who saw it, and how), **regard moved** (anyone in the room whose four numbers moved),
**mentioned later**.

## Baseline (main at 68d9ebda, 2026-11-26): `results/baseline/`

| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | mentioned later |
|---|---|---|---|---|---|
| draw | 10 | 4 | 4 (barkeep gun:look, earl look, fiddler gun:look, saloon_girl gun:look) | 10 | no |
| holster | 9 | 7 | 3 (barkeep mood, rancher said, saloon_girl mood) | 0 | no |
| shove | 10 | 4 | 4 (barkeep look, earl look, rancher look, saloon_girl look) | 5 | no |
| shot | 9 | 7 | 6 (barkeep shot_seen:act, earl shot_seen:act, fiddler said, rancher said, saloon_girl said, storekeeper shot_seen:act) | 7 | yes: barkeep: "Somebody take that iron off him."; liveryman: "There was shooting right here. One shot. Never saw who." |
| sit | 11 | 0 | 0 | 0 | no |
| win_pot | 9 | 0 | 0 | 6 | no |
| knock | - | - | - | - | not measured: saloon B is an open house, its door takes no knock (`at_door` empty) |
| crowd (0.6 m, 20 s) | 10 | 4 | 0 | 0 | no |

("news records 1" in the raw rows is Earl down at 01:47, No Law's night, not the verb.)

What it showed, for the step's two verbs:
- **The shove:** the rancher, shoved from behind, said nothing (CivilianBrain dropped a deed done behind
  a man's back, even one done to him); those who saw it only gave the room's hush look, no words; regard
  moved (the rancher's twice) but every band stayed "wary", so nothing showed as you passed; TownNews made
  no record of a shove, so nobody ever brought it up.
- **The shot:** answered well already: six of seven who saw it reacted, all moved to afraid or cold, and
  it was told on ("The new man fired, right here..."). Its fault was words: "Get in. Get in and shut it."
  from the saloon girl, already inside the saloon. Also seen: the barkeep's "Don't shoot! I got a family!"
  six times while the bench walked past him gun in hand (a gun on him each time: not the shot's; left).
- Not this step: sitting and the won pot get looks from the table at most and no words; standing 0.6 m from
  a man for 20 s gets nothing (the crowd deed moves no regard and has no reaction); the holster's answers
  are the draw's settling.

## After step B (the shove and the shot fixed): `results/after/`

| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | mentioned later |
|---|---|---|---|---|---|
| shove | 10 | 5 | 5 (all looked; the rancher said "Please, I don't want any trouble."; the barkeep "Not in my place. You want to push folks about, do it outside."; the saloon girl "Leave him be, mister.") | 5, all cold (were wary) | yes, from half a minute on: "The new man put hands on me, right here. No call for it." (the rancher); "You put hands on me, right here. I don't forget a thing like that." (to your face); told on: "...That's what the rancher says, anyhow." |
| shot | 9 | 7 | 7 (all looked or ducked; the fiddler "Lord almighty!", the rancher "Get down! Everybody down!"; no "Get in" from inside) | 7: afraid 4, cold 3 | yes: "Somebody take that iron off him."; to your face, "That was you, firing right here. One shot. I saw you." |

What changed (step B):
- The man shoved knows it, shoved from behind or not: he turns to see who and speaks up (`CivilianBrain._on_deed`).
- Everyone who saw a shove looks at Harlan; the first two to come to it, by distance, say so (`_saw_shove`,
  TownBarks `react.shove`, `.woman`, `.bar`).
- One shove seen turns a man cold (data `regard.deeds.shove`; the man shoved minds it half again more), so the
  room turns a shoulder as you pass.
- A shove is TownNews news (`rough`): each who saw it and the man shoved hold it, tell it on, say it to your face;
  not in the same breath (`ROUGH_TELL_S`, 30 s: at first five men told it at once, 0.7 s after).
- The shot's words: "Get in. Get in and shut it." only out of doors (bark ctx `indoors`).
- The bench: `ans_watch` counts a look already on at its start (it began in the verb's own frame) and the
  lines said in that frame come from the bridge's log (the after rows use this; the baseline's shove row
  under it would read the same looks, without the words).

## Step 2, the card table (#1279): `results/baseline_table/`, `results/after_table*/`

The table's verbs: you sat at the south chair (`sit s`) on an ordinary evening; `ans_turn [any|bet|weak|strong]`
waits for your turn (a bet open to you, a hand under or over `call_at`); a nod calls, a shake folds, fire raises
(nothing before #1279), `ans_pot`/`ans_lose` play hands till you win or lose one, G (`press shout`) facing Earl
calls a cheat, `stand` gets up, `watch` stands 1.6 m from Earl for 20 s. "Saw it" adds the table's men (it's done
to their faces). The "reacted" column at the table counts the game's own talk too ("Bet.", "Mister?"), so the
answer lines are quoted below from each run's JSON.

Baseline (main at a68e7b1e, before the step):

| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | mentioned later |
|---|---|---|---|---|---|
| sit | 11 | 2 | 2 (looks; Earl's greeting) | 0 | no |
| call | 9 | 6 | 0 | 0 | no |
| fold | 9 | 6 | 0 | 0 | no |
| raise | - | - | - | - | no verb: fire did nothing at the table |
| bluff | - | - | - | - | no verb (a raise on a weak hand) |
| win_pot | 9 | 2 | 2 (the table's own "you_win") | 5 | no |
| lose_pot | 9 | 2 | 2 (the game's talk; its long wait ran into No Law's murder: Cody at Earl) | 8 | no |
| cheat | 9 | 6 | 1 (the drifter's "Mister?", the game's own; G said "You! Step out here and face me!", a call-out) | 0 | no (Cody's own line, No Law) |
| stand | 9 | 6 | 0 | 0 | no |
| watch | 10 | 2 | 2 looks, no invitation | 0 | no |

After (`after_table`, raise from `after_table3`, call `after_table3`):

| verb | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|
| sit | 2 | Earl's greeting, the table's looks | 2 | news only for the pot, cheat, bluff |
| raise | 6 | Earl: "Big bet for a quiet man." | 6 | not news (small) |
| bluff | 6 | Earl: "Big bet for a quiet man." (they can't know yet; shown down it's `bluff_called`, the test) | 6 | told when shown up (test) |
| call | - | not met on the bench: its runs are the same deal every time, and no man bet into you in 400 s (twice); `test_card_answers::test_a_call_on_a_bet_is_answered` holds it (a nod on a bet: "He's in." / "Stays in. All right." / "Brave.") | (test: each table man keeps it) | no (small) |
| fold | 6 | the drifter: "Can't win 'em all, mister." | 6 | no (small) |
| win_pot | 2 | the table's "you_win" | 6 | yes: to your face, "Saw you clean up at cards, right here. Lucky hand."; told on, "The new man took a pot at cards, right here. Cleaned the table out." |
| lose_pot | 2 | the winner at you ("you_lose") | 8 | (the pot you'd won before it, told) |
| cheat (false) | 6 | Earl: "You calling me a cheat? In front of God and the drifter?"; the drifter: "Easy, now. It's a clean game." | 6 | yes: Earl, "You called me a cheat, right here. Never proved a thing."; told on by the liveryman |
| stand | 6 | Earl: "Mind how you go." | 6 | no (small) |
| watch | 2 | Earl: "You going to stand there all night? Chair's free." at 5.8 s | 0 | - |

A cheat called true (Earl dealt from the bottom this hand or the last; 30% of his deals) wasn't met on the bench's
run: tests/test_card_answers.gd holds it (Earl "caught", the drifter "cheat_seen", Earl's own `caught_him`, news
`cheat_true`), as it holds the bluff shown down and the needle after a big pot.

## Step 3, the bar (#1292): `results/after_drink/`

The bar's verbs (`drink bar` stands you before the barkeep; `drink buy whiskey|round` is E or G there; `drink take`,
`drink sip 1` the glass he set you, fire to drink). They start the game `--no-murder` (`ORDINARY` in `run.py`): the
bench's day-1 evening is No Law's night, whose scene holds the bar, and the first run's orders were all refused
"held". Before this step none of these were verbs (no purse, no order, no glass in hand).

| verb | in the room (10 m) | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|---|
| buy | 8 | 2 | the barkeep: "There you go. Fifteen cents." (in the verb's frame; the strict "saw it" leaves him out) | 1 (the barkeep: `bought`) | no (small) |
| drink | 8 | 6 | the room's looks; nothing said at a first shot (by design: alone at the bar is 45 s, drunk is 4 drinks) | 0 | no |
| round | 8 | 2 | the barkeep: "Round for the house, on him. Glasses up."; the miner: "Obliged to you, mister." | 11 (every man in the room) | yes: to your face, "You bought for the house, right here. I ain't forgot." (the barkeep) |

Held by tests/test_drink.gd, not met on the bench's run: no money, a gun out and the cut-off refused in words; drunk
answered (a word, regard, news); the deputy's "On duty, Deputy?"; a dropped glass's "There goes a glass."

## Step 4, No Law's murder night (#1284): `results/baseline_night/`, `results/after_night/`

Harlan has no gun that night (Sean, 2026-11-30), so the night's verbs are unarmed. Each run: sat in the south chair,
`moment no_law_murder`, then `ans_murder in|at|over` (this lab: Cody come in, at Earl's chair, Earl shot) and the verb:
**sit_still** nothing till the shot; **warn** G as Cody comes in; **grab** E (up out of the chair), to him
(`ans_close cody 0.85`) and E (a shove); **throw** the stranger's whiskey taken up (`drink take`) and E held at Cody.
"Reacted" counts the folk only: Cody and the stranger (act men) are quoted from each run's JSON.

Baseline (main at d0ae1c34):

| verb | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|
| sit_still | 7 | the night's own beats (the stranger's warning, Earl's reply, the shot) | 8 (the shot's) | no |
| warn | 7 | none: G at the table called Earl a cheat ("You're dealing off the bottom!"); Earl's and the stranger's lines are the scene's own | 6 | no |
| grab | 7 | none: E said "Sit still." (held); the shove from the chair met nothing; the room ducked at Cody's shot | 0 | no |
| throw | 7 | none: no glass to be had (the bar's held that night); E held did nothing | 0 | no |

After:

| verb | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|
| sit_still | 7 | (the beats) | 7 | yes: to your face, "You were sat at that table when Cody shot Earl. Never moved."; told on, "The new man was sat right there when Cody shot Earl. Never lifted a hand." |
| warn | 7 | Earl, up out of his chair: "Cody? Now hold on, Cody..."; Cody: "You keep out of this, mister."; the room looks round | 8 | yes: "You hollered to Earl, right here, when Cody come for him. More than the rest of us did."; told on by the liveryman |
| grab | 7 | Cody, his gun on you: "Get your hands off me! Sit down, or you're next.", "Last time, mister. The next one's yours."; the stranger: "Sit down, friend. There's nothing you can do for him."; the room looks | 8 | yes: "You laid hands on Cody, by the saloon, and him with his iron out. Brave or a fool, I ain't decided." |
| throw | 7 | Cody: "Throw another and I'll put one in you."; the stranger's word; the room looks | 8 | yes: "The new man let fly at Cody with a glass, right here. Cody near put one in him." |

What changed: the scene's hold breaks only on a shot or a drawn gun; your hands on Cody and a glass at him are its
own to answer (`SceneHold.answers`), and the beats go on (Earl is shot all the same). Warned before the kick, Earl's
up out of his chair and Cody draws on him standing. From the south chair Cody's 2.0 m off at the kick (`grab_m`
2.3: E is up and at him), 3.5 m at the shot (E gets you up; walk to him and E). The stranger's "What'll you take?"
now sets a whiskey before you (a stand-in for the barkeep bringing it). A man getting up from the held game no
longer gets the table's "Had enough?". Not built: a chair to throw (no picking up props yet).

## Step 5, the law's verbs (#1433): `results/after_law/`

On an ordinary evening (`--no-murder`), the badge on (`ans_badge`), by the rancher at the bar. A stranger given up
before you (`ans_outlaw`, spawned as `saddle_tramp`: the valley has no outlaw of its own on an evening) is G'd (the
arrest), then E'd (let go). The jail is the arrest made at the jail's door (the bridge's `walk` can't route out of saloon
B to it: "no way there", it stops at the door). A townsman past the drunk tank's line (`ans_drunk miner`) is G'd and led
(the same walk stops at saloon B's door: led, not put in). A townsmen's shove (`ans_fight loudmouth miner`, by
Events.deed: no townsman starts one yet) left 21 s (looked away) or G'd 2 s on (stopped). "Reacted" counts the card
table's own talk too ("I'll knock."): the answers are quoted.

| verb | in the room (10 m) | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|---|
| arrest | 11 | 5 | the barkeep: "Well, I'll be. The saddle tramp, in irons."; looks | 4 | yes: "The deputy arrested the saddle tramp, right here." (told on by the barkeep, Earl) |
| let go | 11 | 6 | the tramp: "Obliged, deputy."; the barkeep: "Turned him loose, then." | 5 | yes: "You let the saddle tramp walk, right here." (the storekeeper, to your face) |
| jail | 0 | - | nobody by the jail at 20:30; on the book (`kept`), news `jailed` | 0 | (news held, nobody to tell it that evening) |
| drunk tank | 9 | 6 | the miner: "All right, all right. I can walk."; the rancher: "Lord, Sarge." | 10 | not met: led off, not put in (the walk) |
| look away | 11 | 6 | the miner: "Hey—! There's no call for that."; at 20 s the barkeep: "Some law. The miner could've been killed." | 7 | yes: "The deputy watched me get knocked about, right here, and never lifted a finger." (the miner); "The deputy looked the other way while the miner took a beating." (Earl) |
| stop fight | 11 | 6 | the miner's cry; the room's looks; G: "Break it up! That's enough." (`answered_crime`) | 0 | no (not news: answered) |

What it found: G at a fight with a drunk by (the rancher, an hour into his drinking) led the drunk off and left the fight
to run out as looked away; TownLaw's G now takes a crime near you first (`_crime_near`). The jail and the drunk tank in
the town (put in, sleeping it off) are the social lab's and `test_town_law.gd`'s.

## Step 6, the manners list (#1274): `results/after_manners/`

The small deeds (TownManners, `config/manners.json`). New bench verbs: `earls_chair` (sat in his chair before he comes in,
19:30), `empty_chair` (the same once Earl's buried, `ans_fact nolaw.earl undertaker`), `knock_chair` (a card-table chair kicked
over, `ans_knock_chair n`), `wreck` (one broken, `ans_knock_chair e break`), `bar_spot` (the rancher's end of the bar, before
he comes to it, `ans_spot bar_north`), `stare` (`ans_stare rancher`, 12 s); `ans_manners` logs TownManners' report after each.
Run on the branch before three fixes it found (below); stare and bar_spot again with longer watches (12 s, 90 s).

| verb | in the room (10 m) | saw it | answered (the words) | regard moved | mentioned later |
|---|---|---|---|---|---|
| earls_chair | 3 | 1 | the barkeep at 1.4 s: "I wouldn't. That one's Earl's."; Earl, come in and stood over you: "You're in my chair." | 1 | yes: the liveryman told it on (the rancher's version), with Earl's line |
| empty_chair | 5 | 1 | the drifter at once: "Pick another chair, friend." (he stands behind it) | 1 | yes: the drifter told it on |
| knock_chair | 12 | 2 | the barkeep: "Easy, now. Who's paying for that?"; the table's looks; the drifter carries it back | 3 | no (it's petty: no news) |
| wreck | 12 | 2 | the table's looks, the barkeep's word; the room took the break for a man down ("Somebody fetch Doc!": not this step's) | 3 | yes: "The new man smashed a chair, right here." (Earl, the miner) |
| bar_spot | 5 | 1 (the rancher, coming to it) | the rancher: "I stand there.", crowds you, shoves you 0.7 m aside | the rancher (liking -0.12, respect -0.03) | no |
| stare | 12 | 4 | the rancher: "Help you, mister?" (CivilianBrain's own answer to a stare) | 0 | no (the "yes" is card talk) |
| win_pot | 9 | 2 | Earl and the drifter (No Law's night: the bench runs it without `--no-murder`) | 9 | news records 2; the loser's later line is a day on (test_manners) |

What it showed, and what was fixed after:
- **"The  sat in Earl's chair"**: a told-on version whose `who` was garbled (TownNews' one wrong slot in three) printed an empty
  name; now "somebody" (`TownNews.name_of`). The drifter told his own chair's story as "The drifter didn't like it": reworded.
- **The stare** was tried once, at 3 s: the rancher had his back to you then, so it never fired. Now it's tried each look while
  the stare lasts, till he sees you (`_look_stare`).
- **Regard moved** counts only men in the room before the verb (`ans_snap` before): the rancher came to his spot after it, so
  his move (liking -0.12) shows only in the "after" snapshot (`bar_spot.json`).
- Not on the bench: mud (the valley's street is never wet and saloon B has no mop: `tracked` waits for mud on the boots,
  FloorMarks.mud_of; its act and price are held by `test_manners_valley`), the kindness's drink (a day on: same test).

## Step 7, your own cheat at cards (#1483): `results/after_cheat/`

Sat at the south chair; `ans_cheat` makes the next deal yours with the cheat
key held, so your last card comes off the bottom. `cheat` runs the dials as data has them (each man sees it or doesn't
by his own eyes, `last_cheat.chances`); `cheat_seen` makes it sure for whoever has your hands in view (`notice` high,
nothing hidden; a man whose Senses don't see you still has no chance). The old `cheat` (G calling a cheat on Earl,
Step 2) is now `call_cheat`. "Mentioned later" for `cheat` matched Earl's own deal line and Cody's No Law line, not
the cheat: nobody holds it.

| verb | chances (the table and the room) | saw it | answered at once (the words) | regard moved | mentioned later |
|---|---|---|---|---|---|
| cheat | earl 0.20, drifter 0.16, fiddler 0.03 (across the room), pianist 0 (doesn't see you) | 0 | the hand plays on ("Bet.", "Ain't my night.") | 0 | no (nobody holds it) |
| cheat_seen | earl, drifter, fiddler 1.0; pianist 0 | 3 | the drifter (temper 0.85, rung `called`; the pot under `gun.pot`, so no gun): "Cheat! He dealt himself one off the bottom!", Earl backs him; the pot back, the hand stopped | 6 (the three, and the table and room on the shout) | yes: the drifter, "I don't sit with a man who deals off the bottom." (refused); the liveryman told on, "The new man got caught dealing off the bottom, right here."; "Don't play cards with the new man." |

Step 2's table had nothing silent left (every verb answered at once; raise, call and fold are small, not news, by
design), so no new words there. The ladder's other rungs (a word, the hand thrown in, the pot back, a hothead's hand on
his gun) are `tests/test_card_you_cheat.gd`'s; the social lab's `cheated_at_cards` (20 seeds x 1000 days,
`experiments/social_lab/results/2026-12-03-cheat/`): 47 seen, 47 answered; the rest seen by nobody or with nobody sat.

## Step 8, a bullet hole you put in the saloon (#1495): `results/after_hole/`

On an ordinary evening (`--no-murder`: No Law's night still to come holds the room for its script, and nothing is told
in it), by the rancher at the bar, the revolver out, `ans_wall` turns you to the room's nearest wall 2.4 m up (over
the heads), `shoot 1`. Later, `ans_hole 400`: the next evening at 20:00, you 2.5 m before the hole, watched till a man
points at it and tells it. "Saw it" here is the shot (Senses); who holds the hole that night and how is in `hole.json`
(`that_night`).

| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | held that night | the next evening (mentioned later) |
|---|---|---|---|---|---|---|
| hole | 10 | 8 | 8 (barkeep, drifter, earl, pianist, saloon_girl, storekeeper look; fiddler, rancher said) | 8 | 7 hold it as seen fired (barkeep, earl, fiddler, pianist, rancher, saloon_girl, storekeeper), 4 found it after (drifter, liveryman, loudmouth, miner) | the drifter (found), pointing: "See that? The loudmouth took a shot at the barkeep, a few nights back. Missed by a hand." (who, whom and the night made up); Earl (saw it), to your face: "You put that there, last night. I was stood right here."; the barkeep keeps `holed_wall` |

What it found (the first run): a man who only found the hole told it in the street talk without making anything up
("Nobody knows whose"), and a hole's version came out with "Two shots. I counted them." (one ball made two holes). Both
fixed: a hole's blanks are filled wherever it's told (`TownNews.line_of` -> `ShotHoles.fill`), no count for a hole. A
night made up before day 1 read as unknown ("one night"): `TownNews.NO_DAY` now. The social lab's `shot_the_wall`
(4 seeds x 1000 days, `experiments/social_lab/results/2026-12-03-hole/`): 134 done, all answered (the shot is news on its
own), the hole held by someone in 38; the keeper's grudge where he saw it.


## #1679, the next evening (`ans_trace S [EVERY]`)
`ans_trace` samples the room every EVERY s for S: ShotHoles' `why`, `since_trouble`, each man within 9 m (band, shown,
what keeps him from a bit: mood, hushed, a bit, a show, returning, plays, no chore), and each man holding a manners row
against you (distance, held, may speak, calm, sees you, the day he last said it). The playtest's sequence, then
`ans_hole 1`, `ans_spot bar_north`, `ans_trace 240 5`: before the fix "you far from it" the whole time and no shows;
after, told at +1 s and afraid/cold shown every 30 s (#1679's status entry).
