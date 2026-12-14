# Harlan's notebook: the lines (PROPOSED, #1847)

Status: **PROPOSED**. Every line is this session's, not in an OK'd script; Sean's Script OK on #1150.
Entries 9-10, 17 and 20-23: **Script OK** (the direction pass, #1874; Sean on #1915, 2026-12-14).
The words live in `config/notebook.json` (change them there; this page is their copy for reading).
Each entry is written the moment the story's facts say so; **Next** comes up on screen as `Notebook: ...`
and is written under it. **A townsman** says his line (text only, no voice) if you're far off while it's the newest.

| # | When (the story's facts) | Written | Next (on screen) | A townsman, if you're far off |
|---|---|---|---|---|
| 1 `home` | sheriff.morning=True, !sheriff.shot=True, !sheriff.care=True, !nolaw.murder=True | Supply day. Into town for the month's goods. (The list: Coffee; Flour, 25 lb; Lamp oil; Cartridges, .45; A hinge for the barn door.) | Town by noon: down my track over the ford to the East Road, and west along it. |  |
| 2 `road` | sheriff.shot=True, !sheriff.care=True, !nolaw.murder=True | A shot, close, down by the East Road. | Go and see. It's on my way: down the track, where it meets the East Road. |  |
| 3 `sheriff_in` | sheriff.care=['good', 'poor'], cue.evening=True | Brought the sheriff in to Doc's, on Main Street. Gut-shot. Bad. | Till dark the day's my own: the month's goods, at Hollis's store, the west end of Main Street. After dark, the New Occidental: the big saloon with the balcony, on the corner of Main Street. Its door's on the corner. |  |
| 4 `sheriff_left` | sheriff.care=left him, cue.evening=True | Left the sheriff in the road. A freighter brought him in to Doc's. | The month's goods, at Hollis's store, the west end of Main Street. After dark, cards at the New Occidental: the big saloon with the balcony and the sign, on the corner of Main Street. Its door's on the corner. |  |
| 5 `asked` | day1.asked=True, !nolaw.murder=True | On Doc's cot the sheriff took my arm: go to the New Occidental tonight in his place. A man's waiting on him there. | Till dark, the month's goods: Hollis's store, the west end of Main Street. After dark, the New Occidental, on the corner. Its door's on the corner. |  |
| 6 `invited` | day1.invited=True, !nolaw.murder=True | A well-dressed man stopped me in the street: somebody he works for wants to buy me a drink at the New Occidental, after dark. Somebody to meet there tonight. (The list: Coffee; Flour, 25 lb; Lamp oil; Cartridges, .45; A hinge for the barn door; A bath and a shave.) | Till dark, the month's goods: Hollis's store, the west end of Main Street, past the New Occidental. Gilt letters on the glass. | Hollis's? West end of the street, past the New Occidental. His name's in gilt on the glass. |
| 7 `store_done` | run.goods=True, !run.hinge=True, !nolaw.murder=True | Hollis has the goods sacked by his door, on the book. No hinges. | A hinge for the barn door: Hiram, at the livery across the street from Hollis's. | Livery's across the way. Big doors, feed sign. |
| 8 `goods_done` | run.goods=True, run.hinge=True, !nolaw.murder=True; 5.0-19.5 h | The month's goods got. | Till dark: a bath and a shave at the barber's, next door to Doc's; or sit a while, on the chairs out front of Hollis's or with a drink at the New Occidental. (Sat in a chair, Z lets the time pass.) |  |
| 9 `tonight` | sheriff.care=*, !nolaw.murder=True; 19.5-2.0 h | Evening. | The man's waiting at the New Occidental. The table by the cards. | Cards tonight at the New Occidental. The corner saloon, door on the corner. |
| 10 `cards_again` | sheriff.care=*, !nolaw.murder=True; 6.0-2.0 h; the day after | Missed the meeting at the New Occidental. | He's there again tonight, they say. | Cards every night at the New Occidental. The corner saloon, door on the corner. |
| 11 `earl_shot` | nolaw.murder=earl, !nolaw.earl_died=True | Cody shot Earl at the card table. | He's breathing. Get him up to Doc's, on Main Street. |  |
| 12 `earl_dead` | nolaw.earl_died=* | Earl's dead. Cody shot him. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the New Occidental, or home past the ford) and the story goes on. |  |
| 13 `earl_at_docs` | nolaw.earl=doctor's, !nolaw.earl_died=True | Got Earl to Doc's. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the New Occidental, or home past the ford) and the story goes on. |  |
| 14 `night_over` | nolaw.murder=['done', 'broken', 'cody_down', 'no_cody'], !nolaw.earl_died=True, nolaw.earl={'not': "doctor's"} | A bad night at the New Occidental. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the New Occidental, or home past the ford) and the story goes on. |  |
| 15 `morning` | nolaw.morning=True, !nolaw.sheriff=True | Morning. The sheriff's still at Doc's. | Stay about town. Doc will send if he's worse. |  |
| 16 `summoned` | nolaw.sheriff=dying | Doc's sent for me. The sheriff's sinking. | Go to Doc's, on Main Street, past the hotel. | Doc's been asking for you. His place is past the hotel, on Main Street. |
| 17 `sheriff_dead` | nolaw.sheriff=dead | The sheriff's dead. A sorrel horse, a white face, and one word: friend. | Doc says the funeral's tomorrow, ten o'clock, at the graveyard up the hill past the church. |  |
| 18 `funeral_today` | nolaw.funeral_due=today, !nolaw.funeral=True; 5.0-11.5 h | They bury the sheriff today. | Ten o'clock, at the graveyard up the hill past the church. | Funeral's up at the graveyard. Past the church, on the hill. |
| 19 `baron_offer` | nolaw.offer_heard=True | At the grave the Baron offered for the widow's place. The only sweet water for miles. |  |  |
| 20 `buried` | nolaw.funeral=['attended', 'distance'] | We buried the sheriff up on the hill. | Doc wants me at his office tomorrow, middle of the morning. A man to hear out. |  |
| 21 `funeral_missed` | nolaw.funeral=missed | Missed the sheriff's burying. | Doc wants me at his office tomorrow, middle of the morning. A man to hear out. |  |
| 22 `doc_word` | nolaw.funeral=*, !nojustice.met=True, !nojustice.ending=True; 6.0-18.0 h; the day after | A new day. | Doc's office, middle of the morning. The man he wants me to hear. | Doc's asking after you, Deputy. Says it won't keep. |
| 23 `trail` | nojustice.trail=hideout, nojustice.hideout={'not': 'fought'}, !nojustice.ending=True | Joe's read the trail to where they hole up. | Go with Joe. He wants the red shirt. |  |
| 24 `fought` | nojustice.hideout=fought, !nojustice.ending=True | The hideout's taken. Kett's barred in the line shack. | Get him out of there. |  |
| 25 `kett_done` | nojustice.ending=* | Done with Kett. | Home, and sleep. |  |

The watch: in the book's corner, and under every cue ("Day 1, twenty past six in the morning by the watch"), the hour to the nearest five minutes as a man reads it.

Also changed (#1847): config/cues.json's `evening` lines name the saloon by its sign, the New Occidental (Sean's name, #886), not the Salt Creek.
