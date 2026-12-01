# Changes for gameplay: where the scripts now differ from the game (#1056)

Written by the story session of 2026-11-17. The scripts lead; `config/moments/` is gameplay's data and was **not** changed.
Nothing here is done until Sean taps Script OK on the three pages. Then a gameplay session makes these changes,
with their tests (several tests check a line's words).

## 1. Lines in the game that the scripts re-word

| File | Key | Script line | The game says | The script says |
|---|---|---|---|---|
| `config/moments/no_justice_hideout.json` | `lines.call_two.any.0` | no_justice.json `fight.crew_call` | (add beside the built wording) | Behind the woodpile! (**left**: the hideout has no woodpile in the kit yet; its `call` waits on one, #1060) |
| `config/moments/no_justice_hideout.json` | `lines.joe_runs.any.0` | no_justice.json `fight.joe_call` | The red shirt. He runs. | Left. By the wagon. / Two. Behind the logs. / Red shirt's running! The shack! (**the third is built**, at Kett's run; the two target calls wait on placed calls in the fight, #1060) |

The rest of this section was done in #1060 (2026-11-30).

## 2. New lines

Each waits on its fact (`when`). A line whose fact isn't in the game yet waits on section 3.

| Script line | Speaker | When | Words |
|---|---|---|---|
| sheriff_road.json `evening.doctor.ball` | doctor | any | One ball, and low. Fired from a horse, by the line of it. Whoever it was didn't get down to make sure. |
| sheriff_road.json `day2.door.coat` | doctor | nolaw.carried_earl = yes (Earl's blood is on your coat) | The sheriff's not been told about Earl. Button your coat. |
| sheriff_road.json `day2.blood` | sheriff | clear, and nolaw.carried_earl = yes | Whose blood is that on you? ... That ain't mine. |
| sheriff_road.json `day2.blood_doc` | doctor | clear, and nolaw.carried_earl = yes | A man cut himself at the saloon. Lie back. |
| no_law.json `town.you_packed` | townsman | sheriff.care = good (you packed the wound) | Doc says that wound was packed proper. Says you done it. |
| no_law.json `table.asks_left` | stranger | sheriff.care = left | You'd have come down that road yourself this morning. ... See anything of it? |
| no_law.json `table.asks_nod` | stranger | nolaw.told_stranger = yes | Did he. |
| no_law.json `table.asks_shake` | stranger | nolaw.told_stranger = no | No. I'd not think he could. |
| no_law.json `table.asks_none` | stranger | nolaw.told_stranger = none | No matter. |
| no_law.json `after.lifted` | barkeep | nolaw.carried_earl = yes | He owes me four dollars. |
| no_law.json `carry.earl` | earl | nolaw.carried_earl = yes; while his blood loss lets him | Mind my arm. / I left my hat. / Tell Cody I'll make it good. You tell him. / It was only a dollar. / ... |
| no_law.json `carry.street` | townswoman | nolaw.carried_earl = yes | Is that Earl? ... Lord. Doc's got his lamp lit. Go on. |
| no_law.json `carry.door_wait` | doctor | any | Who is it? I've a man dying in here. / I hear you! I've only the two hands. |
| no_law.json `carry.door` | doctor | any | The man wants burying, not doctoring. (Sean's wording, 2026-11-18) |
| no_law.json `carry.two` | doctor | sheriff.care = good or poor (you brought the sheriff here this morning) | That's two you've carried to this door today. |
| no_law.json `carry.this_one` | doctor | sheriff.care = left (you left the sheriff on the road) | This one you carried. |
| no_law.json `carry.lay` | doctor | any | Lay him in the front room. On the table. There's a sheet on the chair. / Then go home. I've the sheriff to sit with. |
| no_law.json `morning.you_carried` | townsman | nolaw.carried_earl = yes | They say you carried him clear up the street. ... That his blood on you? |
| no_law.json `morning.coat` | townswoman | nolaw.carried_earl = yes | Cold water, Mr. Harlan, not hot. Hot sets it. |
| no_law.json `morning.followed` | townsman | nolaw.followed (you went out after Cody) | Somebody saw you go out after him. On foot. After a man on a horse. |
| no_justice.json `doctor.cowboy_carried` | cowboy | nolaw.carried_earl = yes | He's the one carried Earl up here. Still got him on his coat. |

Done in #1060 and taken out: the day-2 door, heard, second shake, for now and not enough; the table's drink, talk and good man; the funeral's new lines; the cowboy at the table, Joe on the trail, Kett's second bargain, Joe's shake. Left: scenes not built (the evening at the doctor's, No Law's evening town, the carry, the morning, the jail, the release) and the lines waiting on `nolaw.carried_earl` or `nolaw.told_stranger`.

## 3. StoryState facts the callbacks need that the game doesn't set yet

| Fact | Values | To set where | Used by |
|---|---|---|---|
| `nolaw.carried_earl` | yes / no | gameplay to add with #1057 (carrying a man) | day2.door.table, day2.door.coat, day2.blood, day2.blood_doc |
| `nolaw.told_stranger` | yes / no / none: your nod or shake when he asks if the sheriff could talk | gameplay to add, with the question (table.asks is not built) | table.asks_nod, table.asks_shake, table.asks_none |
| `nolaw.sent_by` | doctor / nobody | gameplay to add (s26) | town.send_doc |

Every other fact the scripts' `when` fields name is set by the game now (`sheriff.care`, `nolaw.seen_from`, `nolaw.followed`,
`nolaw.accepted`, `nolaw.funeral`, `nolaw.deputy`, `nojustice.ending`, `nojustice.answer`, `nojustice.joe`).

`sheriff.shook` and `nojustice.kett_saw_joe` are set by the game since #1060. `nolaw.carried_earl`, `nolaw.told_stranger` and `nolaw.sent_by` belong to scenes not built yet: #1057 (carrying Earl) and No Law end to end (#876).

## 4. Things, not lines

- **The stranger's question** (`no_law.json` `table.asks`, `table.asks_left` and the three answers): a nod-or-shake wait at the table before Cody comes; sets `nolaw.told_stranger`.
- **Earl is carried to the doctor's (Sean, 2026-11-17; #1057):** the murder leaves Earl down and bleeding, not dead; the barkeep sends Harlan (`after.help`); scene `carry` (Earl on the way, the doctor through the door, at the door, the front room); the body under a sheet in the doctor's front room on day 2 (`morning.body`, `morning.undertaker` there); `nolaw.carried_earl`, and `nolaw.earl` = doctor's or saloon in place of undertaker. The blood on Harlan's coat is read by `sheriff_road.json` `day2.door.coat`, `day2.blood`, `day2.blood_doc`.
- **Still art's:** the stranger's bald-faced sorrel at the saloon's rail, the Baron's buggy and the widow's gate (#906); the rifle on the sheriff's saddle (S14).
- Done in #1060: the hat comes off at `cabin.knife` (`nojustice.kett_saw_joe`), the funeral's `town_2` is the barkeep's, and the stranger's three aimed lines and his leaving word are cut (he looks at a gun and says nothing; the hand on your shoulder isn't built).

## 5. Flagged by the blind reader and kept (Sean's lines, or fixed in the game)

| Script | Line | Words | Why it stays, and what Sean could change |
|---|---|---|---|
| sheriff_road | `road.hail.clear` | Keep your hands where I can see 'em. | Built; it never plays (the hail is said once). The reader heard a film lawman. Drop it when the line is next touched. |
| sheriff_road | `road.ask_again.weak, road.shake.weak` | Please. / Don't... don't leave me here. | Built, and Sean picked takes for them. The reader says a man who gives orders wouldn't plead; that he does, once he's weak, is the point of the three bands. |
| sheriff_road | `road.idle.clear, town.doctor_after.good` | Sun's coming up. Ain't that something. / Somebody packed that wound, and packed it right. That's bought him some hours. | Built, and Sean picked takes of both. The second reader doubted 'Ain't that something' and 'bought him some hours' for 1882. Plainer, if Sean wants: 'Sun's coming up.' / 'That wound was packed right. It's given him some hours.' |
| no_law | `murder.gloat` | Ain't no law left in this valley to save you now, Earl. | Sean's beat, built, and S2's plant. The reader heard a killer speaking the title; that is what it is for. |
| no_law | `table.warn, murder.fetch` | the stranger's and the barkeep's built lines | Built and fixed (VOICES.md); 'Don't move, friend' is S40. The stranger's `after.word` and `after.aimed` were re-made on Sean's call of 2026-11-18 (#1059, #1288): part 1. |
| no_law | `murder.accuse` | Earl, you cheating son of a bitch! | Sean's redo of 2026-11-12, as he worded it. |
| no_law | `funeral.offer` | A hard day, ma'am. When that place grows too much for you, come to me first. You'll not find a fairer figure. | Not kept: re-worded as one long sentence, because both readers said the Baron spoke in short sentences against his brief. The old words are in the line's `was` if Sean prefers them. |
| no_justice | `cabin.ask, fight.mine` | Are you going to stop me? / That was mine to take. | Sean's lines (2026-11-09), word for word. `cabin.unclear` became 'Is that yes?' on his call of 2026-11-18 (part 1). |
| no_justice | `fight.crew_*` | I'm hit! / There's only two of 'em! | Barks in a gunfight: plain on purpose. |

## 6. Sean's five calls of 2026-11-18 (#1059), applied 2026-11-26 (#1288)

1. "That's not the way this works, son." -> "That ain't how it's done, son." (`day2.shake.clear`, `.twice`, `.fading`; No Law's copy of day2 too).
2. Joe's "Is that a yes?" -> "Is that yes?" (`cabin.unclear`).
3. The doctor at the door -> "The man wants burying, not doctoring." (`carry.door`, new, not built).
4. The stranger re-made in his own voice: `after.word` and all three `after.aimed` (part 1). The 2026-11-17 reader's third flagged
   line wasn't recorded by name, so all his gun lines were re-made. One blind read (DIALOGUE.md part 4), its picks taken.
5. "Gut-shot" -> "shot in the belly" (`road.ask.clear`, `town.doctor.clear`); both lose their takes on the sheriff's page.

Story docs that quote the old words (VOICES.md, SETUPS.md) were updated; the mission cards (`docs/story/missions/`) wait for #959.

## 7. Sean's board notes of 2026-11-23 to 2026-11-29, applied 2026-11-29 (#1362)

1. "Did they call it a pistol in 1882?" (`day2.pistol.clear`): yes, everyday speech then beside "revolver" and "six-shooter". Unchanged; answered on #1059.
2. "Remove line" (`after.aimed`): the stranger's three gun lines cut (part 1; kept in no_law.json's `cut`).
3. "Cut" (No Law's beat 19): the stranger's leaving line `after.word` cut; he goes without a word (part 1; in `cut`).
4. "14 comes before 13": Cody's "Ain't no law left..." before the shot (`murder.gloat`'s trigger; No Law's beats 13 and 14 swapped in MISSIONS.md and missions/1_opening.md).
5. "Call him Kett" (`fight.runs`): the crew yell "Kett!", not "Red!"; Harlan first hears the name there (K3, VOICES.md).
6. "He wouldn't know Harlan... sat with the bold cowboy" (`cabin.bargain_table`): Kett wasn't in the saloon, so he sells what he knows, who pays, and the line plays whatever Harlan did at the table. Read blind once.

## 8. What Kett's men did at the camp (Sean, 2026-11-30, #1059), written 2026-11-30 (#1376)

Waits on Sean's Script OK on No Justice's page like the rest.

| File | Key | Script line | The game says | The script says |
|---|---|---|---|---|
| `config/moments/no_justice_camp.json` | `lines.what.any.0` | no_justice.json `camp.what` | Six men. One says seven. They shot the dogs first. We were four days out, after elk. | Six men. One says seven. They shot the dogs first. Two old men. My wife's grandmother. Two women down at the creek. They killed them and they scalped them. Three of them raped my wife. Then they killed her. They scalped her too. We were four days out, after elk. |

New lines, in the cabin (`config/moments/no_justice_cabin.json`), before `cabin.knife`: `cabin.scalps` (Joe, "Four. Five. ... And hers.", as he takes the scalps off Kett's saddle) and `cabin.not_mine` (Kett, "That ain't... that ain't my rig! That's one of them boys' out there. I never raised no hair in my life, Deputy, I swear to God!").

A thing, not a line (S52): Kett's saddle on a peg inside the cabin door, S. KETT cut in the cantle, the scalps tied at its strings, for the prop lab; Joe takes them down one at a time (an act in the world, no cutscene) and keeps them to bury. Nothing at the camp shows the dead's wounds.

Also (Sean's board note, 2026-12-01): `config/moments/no_justice_camp.json` `lines.cowboy_table.any.0` (no_justice.json `doctor.cowboy_table`), the game says "That's the one sat at Earl's table. Sat right there."; the script says "That one was in the saloon when Cody shot Earl. Never got up out of his chair." (Harlan sat at the stranger's table, never Earl's.)
