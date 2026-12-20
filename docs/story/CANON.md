# Canon: everything settled, in one list

Read this first. Sean, 2026-12-03: "is there anywhere we have all of our ideas like this kept so that we can
review the other character cards?" This is that place (#1508). It was gathered on 2026-12-04 from every issue
comment that quotes Sean or says DECIDED (365 comments on 198 issues), the story bible (`OUTLINE.md`,
`MISSIONS.md`, `CONTRADICTIONS.md`, `SETUPS.md`, `VOICES.md`, `WORDS.md`), `docs/briefs/` (hotel, townsfolk, booze,
ute-dress, valley-plan, church, town), `docs/missions/` (STORY, DECISIONS), `docs/TOWN.md` and `DESIGN.md`.

**How to read it**
- One line is one fact, in plain words, then its source. Every line here is **settled**: Sean said it or said yes
  to it. Each has an id (H4, B2) so a card, a script or a PR can point at it.
- Sources: `#830 C10 b` is his pick on that issue; `#1146, 2026-11-24` a comment of that date quoting him;
  `OUTLINE`, `VOICES`, `hotel.md §5` a doc that records his call. The date is the day he said it.
- **Later wins.** Where he changed his mind, only the later word is listed, and the old one is named in the same
  line ("was: ...") so nobody builds on it.
- What a session proposed and he hasn't answered is **not here**. The last two sections hold those: "Unsettled"
  (two sources disagree, or a decision opened a hole: his to pick) and "Proposed, waiting on his word".
- The townsfolk's names and sheets (`people.json`) are **proposals** until his Person OK on the People board: a
  name there is not canon yet, but for Claude Bérubé (his own) and the names the bible fixes (P2).
- Adding to it: when Sean decides something, add the line with its source in the same PR that acts on it, and
  move or strike the "Unsettled" line it answers.

## 1. The world

- W1. Salt Creek, Colorado, 1882. One town in one valley about 4 km across. `DESIGN §1; valley-plan §2 (Sean, 2026-11-08)`
- W2. Water is the stakes. In 1882 Colorado the first to use water owns it. `DESIGN §5; OUTLINE, Act II`
- W3. The valley is dry; the creek is small (2 to 4 m wide, ankle to knee deep). `valley-plan §5 (Sean, 2026-11-08)`
- W4. The game has one town, and the hotel stays its biggest building. `#1244, 2026-11-25: "it's just one town and can keep the hotel as the biggest"`
- W5. Every building stays enterable and explorable; none becomes a front with sealed rooms. `#1244, 2026-11-25`
- W6. The town keeps local time (no standard time until Nov 1883). Clocks and a pocket watch are how the player tells the time; nothing on screen. `#789 (2026-11-10); #1030, 2026-11-16`
- W7. A few years past 1882 is fine for pictures and props. `#1030, 2026-11-16`
- W8. The town runs on a calendar that goes on whatever the story does: the daily train, the stage, freight, payday. `#276, 2026-10-22: "I want the life to keep running"; OUTLINE "How the order works"`
- W9. Payday is rowdier: a night you notice. `#276, 2026-11-01`
- W15. Payday is every weekend: every Saturday night is a payday night in town. `#1941, 2026-12-14: "pay every weekend only because I don't anticipate the game going for months"` (was: the roster's every second Saturday)
- W10. No day count. "The story doesn't advance until it should advance." A thread moves when its conditions are met; people nudge, nothing forces, and a nudge is never a deadline. `#546, 2026-11-01` (was: DESIGN's 30 days, then ten)
- W11. The town only knows what it can find; news is retold a little wrong the next morning. `#851, 2026-11-12; #276`
- W12. Rubble stays: what's broken stays broken. `DESIGN §8`
- W13. Buildings differ by wealth, age, purpose and who built them. `#695, 2026-11-07: "I don't want these dark gray houses everywhere"`
- W14. The dead are carried out and buried at the cemetery; a grave can be dug up later. `#259, 2026-10-22`

## 2. What's forbidden, and the rules of the writing

- R1. **No romance between Harlan and the widow, ever.** `VOICES, The widow (D, 2026-11-03)`. DESIGN's old endings ("marry the widow") are dead.
- R2. **No shooting animals:** no hunting, no wolves, no animal targets. `DESIGN §5 "Reasons to fight" (Sean, 2026-10-01)`
- R3. **Horses are the only animals made** (see U8 for Blue and the cats). Horses can be hurt. `#276, 2026-10-22 and 2026-11-03; #546, 2026-11-04`
- R4. **Slurs: a few, from the worst men only** (Kett, Cody, the loudest man at the rope), at moments that matter; never from the journal, the paper or anyone the game wants liked. `#830 C13 b (2026-11-11); WORDS rule 7`
- R5. **Joe is never the joke.** No line pairs Harlan with Joe to mock either; nothing turns on his being Ute. `#1312, 2026-11-27: "Never about Joe"`. His English is exact and plain, never pidgin. `WORDS, Joe; DIALOGUE 3.9`
- R6. Indigenous, Chinese and Mexican people are real people with their own lives, written with research and care, never props or stereotypes. `DESIGN §5 "History, handled with care"; TOWN §13`
- R7. Nothing racist on any stage: no blackface, no minstrel acts. `#874, 2026-11-13; #1143, 2026-11-21`
- R8. Sexual violence is never shown. What was done at Joe's camp is **said plainly, never shown** (J4). `DESIGN §5 (Sean, 2026-10-06); #1059, 2026-11-30`
- R9. The young woman held at the hotel is held by debt; **nothing sexual is shown or said outright**, and it is never shown as trafficking. She is not Chinese, Mexican or Native: "the story already puts Joe's people through enough". `#1146, 2026-11-24; #1508 (Sean, 2026-12-03)`
- R10. Roles only, no names ("Sheriff", "Doc", "ma'am"), until a script needs more. Joe stays Joe: his own name is not ours to make up. `#830 C14 c (2026-11-11)`
- R11. No spoken line says Harlan's name, but the built ones. Townsfolk say "Deputy", "mister" or nothing. `DESIGN §9 (Sean, 2026-10-06); #1207, 2026-11-23`
- R12. People speak written, recorded lines; the player answers by suggested replies, the nod and the talk keys: no typing, no AI in play (Sean, 2026-12-19, #2095; was: the AI reads what the player types). Nothing is voiced before Sean's Script OK. `DESIGN §9 (2026-10-06); #807`
- R13. Period words and facts; no modern phrasing; each voice distinct; no line repeated across people. The standard is top tier. `#1207, 2026-11-23; #1423, 2026-12-01: "I want it to be top tier"`
- R14. The story's cast and the dozen people met most get Sean's read; background people's lines are blind-checked and go in without it. `#1207, 2026-11-23`
- R15. No banner or title card. A mission's name is a line someone says in it, which Harlan writes as the heading of that journal page; a different ending can add a second line under it. `#739, 2026-11-09`
- R16. Choices are asked by a person and answered in the world: a nod or a shake, or by acting. No menu, no dialogue wheel. `#738, 2026-11-09`
- R17. Systems, not scripts; scenes are played in the world, not cutscenes; the camera stays the player's. `DESIGN §2; #276`
- R18. Everything the player does gets an answer, at once and as a mention later. `DESIGN §2.6 (Sean, 2026-11-26); #953`
- R19. First person only; almost no HUD; no quest markers. Leads come as rumour, a rider, a letter, a shot. `DESIGN §3, §11.1`
- R20. Tone: grounded and gritty, with humour. `DESIGN §2.4`
- R21. A secret is never told before its beat (VOICES, "Who knows what": K1 to K14). `VOICES; townsfolk.md §5`
- R22. Joe's people dress plain and true to 1882 (trade cloth, calico, blankets, plain moccasins): no beads, feathers, headdresses, breastplates, paint or ceremonial things; never a generic Plains camp. Nothing of theirs comes from an AI image. No letter to the tribe. `ute-dress.md (Sean, 2026-11-19); #1096`
- R23. No "Indian" brands or pictures on a label: "the Utes are real people in this story". Brand names are invented, never real. `booze.md, rules (Sean, 2026-11-24)`
- R24. Nobody has a perfect smile in 1882. Men relieving themselves: back turned, implied. `#726, 2026-11-09`
- R25. The drunk's jokes about Harlan: fouled-trousers jokes in period words (never "pants"), small-pecker jokes, "confirmed bachelor" innuendo with no slurs. The joke is on Harlan and nobody else. `#1312, 2026-11-27`
- R26. A secret hidden in the valley is explained by the world; a player who looks finds it; no glowing markers. `#1353, 2026-11-28`
- R27. Performance never fakes what the player sees or does. `CLAUDE.md (Sean, 2026-10-25)`

## 3. Harlan

- A1. The player is **Thomas Harlan**, a homesteader, former army hospital steward and ex-sergeant. His hands know wounds. `OUTLINE; the built sheriff says his name; #693, 2026-11-09`
- A2. **Rourke was his old commander.** The past is real and is planted early. `#830 C15 a (2026-11-11)`
- A3. He keeps a small spring on his claim, south-east of town (713 m over the town bridge). The widow's creek right is the valuable one. `#700, 2026-11-08` (was: "the best spring in the valley")
- A4. He walks on day 1; he has **no gun on night one**, and gets the sheriff's revolver on day 2. `MISSIONS "Sean's newest decisions" 2 (2026-11-17); #1284, 2026-12-01`
- A5. The sheriff's **Winchester** comes only from the widow, at her place. `OUTLINE (D, 2026-11-09)`
- A6. **Dynamite** comes mid-game from the miner: single sticks first, bundles at the end. A bundle is four sticks. `#546, 2026-11-04; #647`
- A7. He is a **deputy** throughout, "only for now", until the county names a man. `MISSIONS, newest 4 (2026-11-17); #830 C12 a`
- A8. His wounds don't last: recovered within a day. He wakes at the doctor's; with no doctor in town, in the barber's chair. Townsfolk still limp, lose arms and die. `#1093, 2026-11-19` (was: DESIGN's lasting wounds)
- A9. The game saves only when he sleeps in a bed. `DESIGN §3; #953`
- A10. Shooting the unarmed: there is no rule; it's on the player. `#1347, 2026-11-28`
- A11. The arsenal is seven: Colt, coach gun, Winchester 1873, Sharps, derringer, knife, dynamite. `#733; #1347`

## 4. The people the story fixes

- P1. Nobody below has a name but those in P2; each is called by his role (R10).
- P2. **Named by the bible:** Thomas Harlan, Joe, Silas Kett, Cody, Earl, Rourke, the Colters (Brody among them; "the Kid"), Blue (the widow's dog). **Named by Sean:** Claude Bérubé (P16). Names on signs and labels he approved: A. P. Hollis's store, Aug. Riedl's Salt Creek Brewery. `townsfolk.md §2; booze.md (Sean, 2026-11-24); #1207`
- P3. **The sheriff** is the county sheriff; the county seat is down the line. He lived on his claim east of town, where he cut the ditch himself. Early fifties. `#830 C12 a; VOICES; Sean's note, 2026-11-12`
- P4. He is shot in the belly on the East Road late in the morning of day 1 (Harlan hears the shot as he sets out for town; the shooter is gone when he gets there), and dies at the doctor's on day 2 whatever Harlan does; his last words follow how he was cared for. `OUTLINE Act I; #1059, 2026-11-18; #1869, 2026-12-11` (was: before dawn)
- P5. **The man who shot him is the stranger at the card table, who is the Baron's foreman.** He rode a bald-faced sorrel and called the sheriff "friend". `#830 C10 b (2026-11-11); #906 (2026-11-13)` (was: the red shirt)
- P6. **The foreman** is soft-spoken and mannerly, cocky, arrogant and a coward: "that's why the sheriff was only shot in the gut and not finished off". The cowardice is held to a mid-game reveal. `MISSIONS, newest 5 (2026-11-17)`
- P7. **The man who shot the sheriff is not the man who killed Joe's wife.** `#830, 2026-11-13`
- P8. **Silas Kett**, the faded red shirt, leads the Baron's hired guns who raided Joe's camp; he raped and killed Joe's wife. He is not in the saloon on night one. `#796, 2026-11-11; #1059, 2026-11-30`
- P9. **Cody**, one of Kett's crew, kills Earl on night one. He is not the red shirt and not the bold cowboy. He knows who shot the sheriff and who raided the camp: the one witness who can tie the Baron to it. `#744, 2026-11-11`
- P10. **Earl** is the card cheat. `#1056, 2026-11-17`
- P11. **The widow** is the sheriff's wife: two young sons, the dog Blue, the claim and its creek right. She refuses to sell. `VOICES; OUTLINE`
- P12. **The doctor** is the town's one doctor and the county coroner; as coroner he is acting sheriff once the sheriff dies, and he keeps Harlan on. He keeps mostly to his office. `#830 C12 a; #1093, 2026-11-19`
- P13. If the doctor dies, a new doctor comes by train a day or two later, with his own face and name, and the town remembers what happened to the last one. Until then the barber patches people up. `#1093, 2026-11-19`
- P14. **The barkeep** owns the saloon on Main Street, hears everything and sells it to whoever pays. `DESIGN §5; VOICES`
- P15. **The Loudmouth** (freight when sober; a shack on the rear lane) does a few minutes on the saloon's stage on the first night, with a crack about the shot sheriff. A local with a big mouth, not a hired comic. `#810, 2026-11-13`
- P16. **Claude Bérubé**, editor and printer of the weekly Salt Creek Clarion. Born about 1844 at Trois-Rivières, Quebec; a printer's devil at twelve; Winnipeg with the Manitoba boom; hauled a second-hand press to Salt Creek by freight wagon in 1880. A widower: Marie-Louise and their baby son died of typhoid in Winnipeg in 1878. He lives in the back room of his print shop on Main Street with two cats. Polite, precise, talks a little too long, corrects grammar; one glass of wine, never whiskey; honest to a fault. He won't print the Baron's version of things: quietly brave, and a target. Chess by letter with a priest in Montreal; fishes badly on Sundays; a history of Salt Creek he'll never finish; prints the children's compositions free. What he prints the next morning is how the town hears what Harlan did. `#1207, 2026-11-27 (Sean wrote him; his facts are fixed)`
- P17. **The town drunk** is an old war veteran, a different man from the Loudmouth. He mocks Harlan every time he sees him and leaves insults about him round town to find. He calls him "Brevet". He has a past with Rourke, and names Rourke only from Payday Night. A real man under the jokes; the town misses him if he dies. `#1309, 2026-11-27; #1312, 2026-11-27: "let's keep the Rourke past"`
- P18. **The drifter** (odd jobs) is the stagehand who hauls the curtain's line on show nights. `#974, 2026-11-14`
- P19. A **Mexican rancher** (the livery's west end) calls Harlan a gringo; out of his hearing Joe asks, "Harlan, what the fuck is a gringo". `#843, 2026-11-13 (Joe's line word for word)`
- P20. **The bold cowboy** at the doctor's sides with Joe; he is not the murderer. "I'll find something else for him." `#796, 2026-11-11`
- P21. **The miner** teaches Harlan dynamite (A6). `OUTLINE Act II`
- P22. **Rourke** is an Army officer on the Baron's pay, Harlan's old commander. He comes whatever the player does. He dies on the trestle with the train. `#744, 2026-11-11; #830 C11 a, C15 a`
- P23. **The Colters** are a separate outlaw family with their own business, who sometimes cross the Baron and sometimes work for him. The Kid is their youngest. They fill the game's other bad-guy spots (the store, the stage, the bank, the bounty, the small fights); in every Colter job somebody can say who was paying. `#744, 2026-11-11; MISSIONS (Sean, 2026-11-17: "Yup that's perfect")`
- P24. **About 60 real people**, each unique (name, sheet, week, lines, face, voice): everyone in town you deal with, and the cast. Everyone you can walk up to and talk to is one of them. `#1207, 2026-11-23`
- P25. Hundreds of plain men (outlaws, miners, loggers, the section gang, soldiers, passengers) get a light card each: a name, where and when born, a line of who he is, "so each dead bandit has a background". A gang or a crew knows its own by name and buries its own. Kett's crew, the Colters, Rourke and his sergeant are full cards. `#1415, 2026-12-01`
- P26. A townsman's death brings a funeral and the lines on his card. A man nobody knew gets the shared lines; an unclaimed stranger's marker carries his name and where he was from. `#1309, 2026-11-27; #1415; #1431`
- P27. Everyone has a home. `DESIGN §11 (Sean, 2026-10-06); #276, 2026-11-07`

## 5. The Baron and his men

- B1. The cattle Baron wants every drop of water in the valley, and he is patient. `DESIGN §5; OUTLINE`
- B2. He can't use the Army against a quiet town (the Posse Comitatus Act, 1878), so he sets out to make Salt Creek **look like a town in revolt**: staged attacks, telegrams, fights in front of an Army captain. `#744, 2026-11-11`
- B3. He keeps his hands clean: Kett's crew are his hired guns and do the dirty work. `#744, 2026-11-11`
- B4. His foreman shot the sheriff over the family's water right (P5). `#906; valley-plan, Decisions 4`
- B5. He offers the widow a price for her claim at the sheriff's graveside. `OUTLINE Act I (D, 2026-11-09)`
- B6. The raid on Joe's camp was his **provocation**: he wants a Ute "outbreak" for his telegrams to the Army. `#830 C4 a`
- B7. He planned the train wreck and the sawn floor for the same day: **two barrels**. Saving the pay changes nothing for him. `#830 C1 a`
- B8. The cabin finishes Kett's crew, so he hires the Colters for the widow's farm. `#830 C5 b`
- B9. **He owns the hotel** (section 6). `#1146, 2026-11-23`
- B10. His town house is masonry (brick or cut stone, Italianate), on the rise west of town above the creek bend. His ranch is on the south-east upland; his range is inside the valley. `#666, 2026-11-04; #700, 2026-11-08`
- B11. His papers travel in an iron-plated coach with guards inside. What the papers are is open. `#736, 2026-11-09`
- B12. He has an account of events he wants printed, and Bérubé won't print it. `#1207, 2026-11-27`
- B13. Townspeople are on his payroll, owe him, fear him or are against him; every card says which. `#1309, 2026-11-27`
- B14. The last train carries **his hired men, always**: how many, how armed and what the paper calls them follow the captain's wire. Rourke and a few bought men are the only uniforms. `#830 C11 a`
- B15. That train comes to **seize the town, massacre the Utes and arrest innocent people**. The player learns all three before the mission, each from something seen or heard in play. `#466, 2026-11-30`
- B16. He is arrested alive in his own house; he must survive the breach. `#546, 2026-11-04`
- B17. He drinks Ashby's Private Stock, Strathcorran Scotch, Delaurier cognac and Veuve Morandière. `booze.md §2 (Sean, 2026-11-24)`

## 6. The hotel

- H1. **The Baron owns the Salt Creek Hotel, by a hostile takeover.** `#1146, 2026-11-23; #1508 (Sean, 2026-12-03)`
- H2. **Cornelius Rudd built a plain mine hotel in 1877 and died in 1879 owing on it. The Baron bought the note, called it in and took the hotel.** `#1508 (Sean, 2026-12-03)`
- H3. **He rebuilt it as his opulent showpiece:** fine wood, a small fine bar, a kitchen, carpet and wallpaper, nice rooms, a cellar. `#1146, 2026-11-23; hotel.md`
- H4. **He kept Hester Rudd on as landlady, because the town trusts her.** She is his employee. `#1146, 2026-11-23; #1508 (Sean, 2026-12-03)`
- H5. **Her secret:** she knows what goes on in it (the peepholes at least) and keeps quiet, because the Baron holds Caleb's future and her roof. **Her want:** Caleb out of Salt Creek before the Baron finds a use for him. `#1508 (Sean, 2026-12-03)`
- H6. His ownership shows in the building: his portrait or name, his best suite or a private office. `#1146, 2026-11-23`
- H7. It is where he gives his suppers: Rourke and the surgeon on Payday Night, the captain the next day. `MISSIONS, Payday Night 5 (D v6); hotel.md §1`
- H8. "A corrupt place, three shady doings in it." `#1146, 2026-11-24`
- H9. **The held woman.** A young Eastern or immigrant woman who answered the hotel's own advertisement for a maid, held by "debt" (her fare, her dresses, her board) in a locked room upstairs "until it's paid". The player learns of it through word (a maid who won't meet his eye, a note under a door, talk in the bar) and can get her out. (R9.) `#1146, 2026-11-24`
- H10. **The rifles in the cellar.** Crates of rifles kept to be planted on Joe's people's camp for the "outbreak". Finding them is evidence, and a thread. `#1146, 2026-11-24`
- H11. **The peepholes.** Spy holes between rooms and from a hidden passage or the back stair, and a ledger of guests' secrets kept for blackmail. The player can find the passage and look through. `#1146, 2026-11-24`
- H12. **The way under the lane.** A timbered drift runs about 18 m from the beer cellar's west wall to the cellar of the saloon on Main Street. `hotel.md §5 (Sean, 2026-11-23: "b is awesome")`
- H13. The building: two storeys, painted clapboard in three colours; the name board SALT CREEK HOTEL with 1881 in the pediment; a deep hall with an imperial stair in dark oak on a red runner; a ladies' parlour, the bar, a sample room, the dining room, the office; fifteen rooms, the suite among them; a kitchen wing behind. `hotel.md §9 (Sean, 2026-11-24); #1226, 2026-11-24`
- H14. Its gallery over the walk is an open railed deck with no roof, on posts at the walk's edge, **built to be blown up**: the men who sawed the girder drink on it the night after (the Balcony Ambush). It's fine to blow it off because the Baron owns it. `#830 C9 a; #1215, 2026-11-23; #1146, 2026-11-23`
- H15. Its bar sells the fine grade. Bérubé prints its menus and eats his dinner there at noon. `booze.md §2; #1207`
- H16. Not built or designed: the rigged card room, the judge's envelopes, forged deeds, telegraph copies, knockout drops, salted ore (notes only). `#1146, 2026-11-24`

## 7. The saloons and the stage

- S1. The saloon on Main Street (the build's "saloon B") is **THE NEW OCCIDENTAL**. `#886, 2026-11-13` (was: The Salt Creek)
- S2. It stands on the crossing's north-east corner: a diagonal corner door, a balcony round both streets, an open well over the card tables, a dance hall upstairs with a small stage (a drop curtain, oil footlights) and a dressing room, a cellar on the hotel's side. `#660, 2026-11-10; #867, 2026-11-13`
- S3. The second saloon is the Railroad Saloon, **THE SILVER SPIKE**: small, rough, cheap and cramped, between Back Street and the tracks by the stock pens; teamsters and railroad men; rotgut. Two storeys: the bar below, the dance floor above, one outside stair. `#700, 2026-11-08; #1097, 2026-11-26; #1285, 2026-11-26`
- S4. **Payday Night's dance floor falls in the Silver Spike**, and the dancers come down on the drinkers below. `#1097, 2026-11-26` (was: the Main Street saloon)
- S5. Music at the New Occidental: on ordinary nights the piano player at the upright in the bar room, sometimes the fiddler; on the first night a trio (piano, fiddle, banjo) by that piano; its dance hall keeps a second piano on the stage ("nobody hauls one upstairs"). `#938, 2026-11-14`
- S6. The first night: the Loudmouth's bit; then, if she looks right, a short dancer's act (a long glove drawn off and thrown to the crowd); then the murder, which waits until the player is seated and the game is under way. `#810, 2026-11-13`
- S7. Walk into the dressing room while the dancer is there and she says, "Can I help you, mister?" `#810, 2026-11-14`
- S8. The stage curtain opens by a real line over a pulley, hauled by the drifter. `#974, 2026-11-14`
- S9. The night the sheriff dies, the saloon is louder than ever: no sheriff, drink where you please. `#851 pick 4 C (2026-11-12)`
- S10. The first time into the saloon is at night, on foot, the sound building down the street; every laugh comes from someone you can see. `#810, 2026-11-11`
- S11. On its wall: "Custer's Last Fight" and a regulator clock that shows the game's time. `#1030, 2026-11-16`
- S12. Drink by house: rotgut at the Silver Spike, the saloon's grade at the New Occidental and the store, the fine grade at the hotel and the Baron's. All the invented brands are approved. `booze.md (Sean, 2026-11-24, #1223)`
- S13. **McCready's Opera House** is to come after the slice: about 100 seats (the floor, a small balcony, two private boxes), the boxes built so an assassination is possible. The mission isn't designed. `#1244, 2026-11-26`
- S14. The Opera House has two missions (both to be designed, after the slice): outlaws who come without tickets, one of whom Harlan can throw over the rail and say "No ticket."; and the assassination, **whose target is Bérubé**. `#1938, 2026-12-14; Sean, 2026-12-19: "Yes he would be a good target"`

## 8. The law

- L1. The dead sheriff was the county's. The coroner acts as sheriff, the coroner is the doctor, and Harlan stays on as deputy until the county names a man. `#830 C12 a`
- L2. Day 2: the sheriff asks if he'll take the badge; a nod or a shake; a shake gets "That ain't how it's done, son." `MISSIONS, newest 4; #1059, 2026-11-18`
- L3. Nobody arrests Cody on night one. After the funeral he walks back into the saloon, bold as before, and Harlan, armed now, arrests him: his first arrest in town. `#830 C6 b`
- L4. The jail is stone and plaster, a stepped parapet over the door, a 7 ft yard wall; the cell wing's end wall is the jailbreak wall. `#857, 2026-11-12`
- L5. The law's verbs: arrest, the jail, the drunk tank, let go, look the other way. `#1431, 2026-12-01`
- L6. Free roam gives the deputy small town happenings: a dispute settled with a shake of the head, the town drunk walked to the jail to sober up, a small theft to arrest or let go. `#953, 2026-11-26`
- L7. Evidence is a real system: the papers, the witness (Cody, alive and safe), what people saw. Its strength sets the Baron's fate. `#744, 2026-11-11`
- L8. There is no courtroom at the end. `#744, 2026-11-11`
- L9. A ball the doctor draws out is kept in a dish as evidence. `#1093, 2026-11-19`
- L10. An arrest is worth more than a killing; a bounty pays more alive. `DESIGN §10 (Sean, 2026-10-01)`

## 9. Joe and the Utes

- J1. Joe is a Southern Ute man, a widower, and Harlan's one full companion. A companion has to help, not only stay out of the way. `OUTLINE; STORY (Sean, 2026-11-09); #853`
- J2. His people's community is in the south-west of the valley, on a bench by the creek's upper reach, about 1.9 km from town by the Ute trail. `valley-plan §7 (Sean, 2026-11-08)`
- J3. On night one, while the men were away hunting, Kett's men raided the camp. `#738, 2026-11-09`
- J4. They murdered people in the camp, scalped the dead, and raped and killed Joe's wife. Joe says it at the camp, as a list he gets through. The scalps are found on Kett's men. `#1059, 2026-11-30`
- J5. The survivors know the killer by one thing nobody else wears: a faded red shirt. `#738, 2026-11-09`
- J6. Joe dresses as a cowboy for the ride, and the costume stays: it's what spoils the Baron's outbreak. `#830 C4 a: "Keep the costume"`
- J7. He can't die in ordinary fighting (he goes down, and is got up by ordinary first aid). The rope is the one place he can die, and then he's dead for good. `#546, 2026-11-04; #1114, 2026-11-20`
- J8. If he dies, his grave and his people remain at the camp, and the later missions run without him. `#744, 2026-11-11`
- J9. He is the man the Baron's men want the captain to see (I Am the Law). `MISSIONS (Sean, 2026-11-09)`

## 10. The railroad and the trestle

- T1. The line already runs through the valley when the game starts, and a real train crosses it daily. `#552, 2026-11-04` (was: the rails arrive on day 30)
- T2. The train: engine and tender, two ore cars, a boxcar, an express car (the payroll, with a guard) and a coach. `#552, 2026-11-01`
- T3. The depot is on the town's north edge: a freight room, a water tank, and the telegraph inside it. `#700, 2026-11-08`
- T4. People can come to town by rail as well as by stage. `#546, 2026-11-01`
- T5. The great trestle is about 1.18 km east of the crossroads, 130 m long, its rail 27 m over the creek. It is the game's biggest moment. `#700, 2026-11-08; #638, 2026-11-04`
- T6. Blowing it is never scripted: "the player still has to do a proper job of it". The train goes over coupled. `#658, 2026-11-04; #1377, 2026-11-30`
- T7. The small wagon-road overpass is for the early train missions; the trestle is kept for the end. `STORY, Constraints (Sean, 2026-11-09)`
- T8. The mine's payroll comes on Thursday's train. `#542, 2026-11-01; MISSIONS, Hell on Wheels`

## 11. The mine and the valley

- V1. The mine is silver, in the western foothills; bulk ore goes out by the carload. `#552, 2026-11-04`
- V2. Main Street runs east to west and the sun sets straight down it; homes are south toward the creek, on Creek Street. `valley-plan §2, §3 (Sean, 2026-11-08)`
- V3. Main Street, north side from the west: lumber yard, carpenter, hardware, store, bakery, butcher, saloon, hotel, doctor, barber, undertaker. South side: assay office, blacksmith, wagonwright, livery, the jail, the brick bank and land office. `valley-plan §3 (Sean's yes, 2026-11-08)`
- V4. The church (white frame, a bell tower and spire, a real bell that rings) and the cemetery are on higher ground to the north-west. `church.md (Sean, 2026-11-22); config/buildings/church.json`
- V5. The widow's homestead is in the east; her ditch at the canyon mouth waters the only bottomland there. `valley-plan §6`
- V6. Kett's hideout is a line shack in a box canyon under the southern rimrock. `#700, 2026-11-08; #1091, 2026-11-25`
- V7. Most of the valley is empty land with small fights scattered over it that don't depend on the story. "The town remembers, the land doesn't." `#463, 2026-10-28`
- V8. A landmark butte seen from town; a rough second way out over the southern rimrock; a spring or stock tank in the dry west, which the Baron wants. `#467, 2026-11-09`
- V9. The timber camp is in the north-west foothills. `#700, 2026-11-08`
- V10. There is a gun battle at the mine, among its machinery; the rock crusher can take a body. `Sean, 2026-12-19: "we gotta have some sort of gun fight down there"; "Oh yeah gun battle in the mine"`
- V11. In that fight the miners don't fight beside Harlan: they are people in the way, not to be killed. The crusher doesn't end the game: he wakes at the doctor's (A8). The mine's hoist can be rebuilt to whatever the mission needs. `Sean, 2026-12-19`

## 12. The missions' facts, in order

- M1. **The sheriff on the road.** Day 1, Harlan's monthly supply day: a short morning at his homestead, the shot heard down the East Road as he sets out, the sheriff found fresh-shot on the one road to town (his track joins the East Road; his horse by him). A nod helps him, a shake leaves him; Harlan packs the wound and brings him in to the doctor's by about noon, and the afternoon is the supply run. If Harlan left him, a freighter brings him in. `OUTLINE Act I; #1075, 2026-11-19; #1869, 2026-12-11` (was: dawn, in by about eight)
- M2. **No Law**, night one. The stranger asks Harlan to sit, buys the drink, and they talk of the sheriff ("a good man", who "didn't deserve that") for a minute. Cody comes in shouting, kicks Earl's chair out and shoots him: "Ain't no law left in this valley to save you now." `MISSIONS, newest 1; #796`
- M3. Harlan can only act unarmed (a shout, a shove, a thrown bottle, the gun arm, nothing, or after Cody on foot). No townsman downs Cody before the player acts. `#344, 2026-10-28; #1050, 2026-11-17`
- M4. Earl isn't dead at once: Harlan carries him over his shoulder to the doctor's and bangs on the door. He is dead by the door: "The man wants burying, not doctoring." He lies in the doctor's front room under a sheet next morning, his blood on Harlan's coat. `#1056, 2026-11-17; #1059, 2026-11-18`
- M5. The same night Kett's crew raids Joe's camp (J3). `#744, 2026-11-11`
- M6. Day 2: the sheriff swears Harlan in, gives him his revolver and dies. The funeral; the Baron's offer at the grave. `OUTLINE Act I`
- M7. **No Justice.** Harlan and Joe ride to the hideout and fight Kett's men; Kett bars himself in the line shack and gives up; Joe draws his knife: "Are you going to stop me?" A nod stops him; a shake stands aside. No dynamite to force the shack. `#738, 2026-11-09; #843`
- M8. Arrest: Kett sits in the jail a couple of days; Rourke's officer comes on the train with a federal paper and takes him on the platform "for a crime against a Ute woman", and he walks. `#830 C8 (Sean, 2026-12-02: yes)`
- M9. Then the town splits: some stand by Harlan, others say he should have finished it. `#851 pick 2 A (2026-11-12)`
- M10. Revenge: Joe kills and scalps him. Bodies left are found; hidden or buried, it can stay secret. `#851 pick 3 (2026-11-12)`
- M11. **Joe on the rope**, after No Justice and after the rifle. In the revenge ending the town assumes Joe did it, found out or not. He is hauled up choking, not dropped: three or four chances at the rope from a distance, or close in, fight them off and cut him down. Fail and he is dead for good. `#744, 2026-11-11; #851`
- M12. **The widow's place.** Harlan takes the sheriff's horse home; her boys and Blue; the Baron's stakes at her ditch; she gives him the Winchester. `OUTLINE (D, 2026-11-09)`
- M13. **Cody's arrest** (L3), then **the Water Tower**: Cody is held in the depot's freight room, and the Baron's men come to drop the tank on it; the player can't tell whether that's to free him or to crush him. `#830 C6 b, C7 c`
- M14. **Buried Alive**, then **the Mentor**: men trapped in the mine; the miner's single sticks, then his lessons. `OUTLINE Act II`
- M15. **The farmhouse.** The Colters, hired by the Baron, hold the widow in her own house, the Kid on the porch, until she signs her water right over; the foreman walks up the lane with the deed. `#830 C5 b, C10 b`
- M16. **Hell on Wheels.** One gang is aboard to rob the payroll; two men paid by the foreman have pulled a rail to wreck the train. Harlan stops it, by physics. `OUTLINE Act III (D v2, 2026-11-09)`
- M17. **Payday Night**, that night. The town pulls Harlan into the dance to celebrate the pay; the sawn girder goes and the floor comes down: it happens, whatever he did. He is there as an observer, can be hurt, shouldn't normally die. One or two hard-to-find ways to know beforehand; knowing, he can only be ready. If the pay was lost: a hungry, angry night in the same room, and the floor still falls. Then one doctor and too many wounded, and Rourke with an Army surgeon and a letter already written. `#809, 2026-11-11; #830 C1 a, C2 b, C3 b`
- M18. **I Am the Law**, the next day. An Army captain has one day to report whether the town is in revolt, and the Baron's men stage one. `OUTLINE Act III`
- M19. **The Balcony Ambush**, after Payday Night and after dynamite, on the hotel's gallery (H14). `#744, 2026-11-11; #830 C9 a`
- M20. **The Baron's Shipment.** A log hung on ropes is swung as a ram into the iron coach; no driver as a way in; doing it unseen matters, because whoever sees it tells it as the town robbing the Baron. The papers are evidence. `#736, 2026-11-11`
- M21. **The Bridge Is Out:** the climax (T5, T6, B15). Rourke dies on it. `#744, 2026-11-11; #830 C11 a`
- M22. **The raid on the Baron's house:** the finale. A wall opened; the Baron taken alive. `#546, 2026-11-04; #744`
- M23. **After:** the newspaper and the town's talk say what became of him, by the evidence: a strong case convicts him, a thin one lets him walk or buy his way out. Then Harlan walks the town a few days later, and it shows what his choices made of it. `#744, 2026-11-11`
- M24. Nothing is cut: the undeveloped missions stay as side missions and activities. Tied to the Tracks is the one cut. `MISSIONS (Sean, 2026-11-17); STORY (2026-11-09)`
- M25. The slice is the three opening missions and free roam: one evening in town worth playing with no mission running. `#953, 2026-11-26`

## Unsettled: two sources disagree, or a decision opened a hole (Sean's to pick)

Not picked here. Each says what the cards do meanwhile.

- U1. **What the way under the lane is for now.** H12 (2026-11-23) was the girder men's road to the Main Street saloon's cellar; three days later the floor that falls moved to the Silver Spike (S4), which the drift doesn't reach. Is it the rifles' road, the foreman's private way into the saloon, or does the drift go? *The cards say only that it's there.*
- U2. **Who dug it, and when.** `hotel.md §5` has "the landlady's husband" dig it in 1881 and her close it when he died; by H2 he died in 1879. *Hester's card: Cornelius dug it in 'seventy-eight for kegs, she had it bricked up in 'seventy-nine, and the Baron's builders opened it.*
- U3. **How much Hester knows.** Sean: "the peepholes at least; maybe the rifles, maybe the young woman". *Her card has her know the peepholes for certain, know the woman is there and call it a debt like her own, and know that crates went down that weren't beer without having lifted a lid. Say if that's too much, or not enough.*
- U4. **Who keeps the keys to it all.** The brief gives the hotel a clerk. *The cards propose the Baron's own man at the desk (not carded, no name): he keeps the upstairs key and the ledger of secrets, so Hester keeps quiet but turns no lock herself.*
- U5. **The held woman:** her name, where she's from, which room, and what follows when she's out (where she goes, who comes after her, what the Baron does). #1146 left it to the story session. *She has no card. Addie Pratt is not her (a local girl who goes home to her father at night): Addie is "the maid who won't meet his eye".*
- U6. **The hotel's staff and size.** The brief: a clerk, a cook, two chambermaids, a waitress, a porter and a bartender, fifteen rooms and about twenty beds. The cards: a cook, one girl, a washerwoman and Caleb. *The cards now say about twenty beds; the staff not carded are unnamed extras until he says.*
- U7. **Who boards there.** The roster sleeps the miner, the drifter, the piano player, the fiddler and Mr. Peck at the Baron's showpiece. *The cards: the back rooms and the kitchen table are still Cornelius's boarding house, which the Baron lets stand.*
- U8. **Animals.** "Horses are the only animals" (R3) against the widow's dog Blue (D, 2026-11-09), Bérubé's two cats (Sean's own, 2026-11-27) and "maybe we will make cows" (2026-11-08).
- U9. **Children.** DESIGN: "no children for now"; the widow's two boys are in three missions, and the cards have a boy of 13 and two girls of 10.
- U10. **The band on Payday Night:** upstairs at the Silver Spike with a piano carried up (#1285), or on the New Occidental's stage (#938, `config/band.json`)?
- U11. **The Balcony Ambush's night.** "The night after" Payday is the captain's day, and it needs dynamite the player may not have (s22). And how he knows which men sawed the girder.
- U12. **The landlady's "Rooms are fifty cents"** (#1215): too cheap for the Baron's showpiece.
- U13. **The rope's rifle:** a Sharps from an overlook at 100 to 150 m (2026-11-04) or the sheriff's Winchester, as built (2026-11-09).
- U14. **A school.** The church's file has a schoolmarm and a weekday school; Mrs. Hollis's card wants a school the town hasn't got; Bérubé prints "the children's school compositions" (Sean's).
- U15. **Which bank holds which note.** The cards say "the bank", "the county bank" and "the Denver bank". (The hotel's is settled: the Baron bought it, H2.)
- U16. **The railroad's year.** The cards assume 1881 (Bérubé freighted his press in by wagon in 1880). Nothing of Sean's says.
- U17. **Where Joe's camp is:** north-west on Sean's first card, south-west on the map he approved (J2 follows the map).
- U18. **Where Harlan first meets Joe:** the doctor's office (his card; he flagged it) or sent out to the camp (#738).
- U19. **The foreman's fate** if he is jailed or killed at the farmhouse: he is needed after it (the rail, the raid).
- U20. **The Colters' ending;** who Gang A is on the payroll train; the Kid if he died on the widow's porch.
- U21. **Rourke** if the trestle isn't blown under him (s25). **The rope's cause** if Harlan murdered the surrendered Kett (s1).
- U22. **What the Baron's papers are.** What's in the sheriff's boot (Dig Him Up).
- U23. **The Baron himself:** his name, where he's from, his accent.
- U24. **"Salt Creek"** is still a working title. The hotel's name board carries it.
- U26. **Payday Night's day.** Payday is every Saturday now (W15), but the mine's pay still comes on Thursday's train and Payday Night is that night (T8, M17, B7). Does the floor fall on that Thursday, or do the train and the floor move to a Saturday? *Asked with the start date: `CALENDAR.md`, question 3.*
- U27. **Who says "Harlan".** No spoken line says his name (R11); VOICES has the widow call him "Mr. Harlan, always" and the doctor "Harlan" in private, and the built sheriff and Caleb say it.
- U25. **TOWN.md and DESIGN §5, §9** are from October: thirty days, the railroad coming, a land agent "Vale" with forged deeds, a trial and a gallows, a Chinese family's laundry and eating house, the player's "best spring". Sections 1 to 12 above replace them where they differ; the docs themselves aren't corrected.

## Proposed, waiting on his word (not canon; never build on one)

- The story's start date and its calendar (`CALENDAR.md`, #1943): three starts in 1882, the rule for each mission's day, the Fourth of July, fifteen town appointments.
- The 60 townsfolk's names and sheets (`people.json`; Person OK on the board, #1438) and its seven calls: the barber a Kentucky freedman and the cook Cantonese; the Baron owning two-thirds of the bank; the silver failing; Mrs. Mackay's book of who dined; the horses swapped at the ford; Sills as the Baron's agent; Kern's night beef.
- The mine's layout: straight in, a hoist, then down to the second level (Sean's lean, 2026-12-19: "maybe"; `the-powder`).
- Eight more mission ideas (MISSIONS, 2026-12-19; he likes them, not decided): No Ticket and The Box as wholes, the Magazine, Dry Creek by the powder, the Held Woman's ways in, the Assay, Sarge's Stripes, and the Powder's reason and beats.
- A travelling band that comes in on the payroll train (Sean's idea, #809). Rourke's supper, the foreman on the East Road and the other four new mission ideas (he likes them; not decided).
- Harlan speaking, rarely, in short muttered lines (#546 P9). "Do your duty, Sergeant" and the dream (#546 P4).
- Where each of the three threats of the last train is learned (B15). Where Harlan's past is planted (SETUPS S38).
- The other secrets to hide in the valley (#1353): the named guns, the papers, the tintypes, Sarge's notes as a trail.
- What follows the walk: whether the game goes on.
