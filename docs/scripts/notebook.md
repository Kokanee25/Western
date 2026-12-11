# Harlan's notebook: the lines (PROPOSED, #1847)

Status: **PROPOSED**. Every line is this session's, not in an OK'd script; Sean's Script OK on #1150.
The words live in `config/notebook.json` (change them there; this page is their copy for reading).
Each entry is written the moment the story's facts say so; **Next** comes up on screen as `Notebook: ...`
and is written under it. **A townsman** says his line (text only, no voice) if you're far off while it's the newest.

| # | When (the story's facts) | Written | Next (on screen) | A townsman, if you're far off |
|---|---|---|---|---|
| 1 `road` | !sheriff.care=True, !nolaw.murder=True | Dawn. A shot, a while back, from down by the East Road. | Go and see. North, past the ford. |  |
| 2 `sheriff_in` | sheriff.care=['good', 'poor'] | Brought the sheriff in to Doc's, on Main Street. Gut-shot. Bad. | Nothing more to do for him. Tonight, after dark: cards at the Salt Creek, on the corner of Main Street. |  |
| 3 `sheriff_left` | sheriff.care=left him | Left the sheriff in the road. A freighter brought him in to Doc's. | Tonight, after dark: cards at the Salt Creek, on the corner of Main Street. |  |
| 4 `tonight` | sheriff.care=*, !nolaw.murder=True; 19.5-2.0 h | Evening. | The card game's on at the Salt Creek, on the corner of Main Street. Sit in for a hand. | Cards tonight at the Salt Creek. On the corner, down Main Street. |
| 5 `earl_shot` | nolaw.murder=earl, !nolaw.earl_died=True | Cody shot Earl at the card table. | He's breathing. Get him up to Doc's, on Main Street. |  |
| 6 `earl_dead` | nolaw.earl_died=* | Earl's dead. Cody shot him. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the Salt Creek, or home past the ford) and the story goes on. |  |
| 7 `earl_at_docs` | nolaw.earl=doctor's, !nolaw.earl_died=True | Got Earl to Doc's. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the Salt Creek, or home past the ford) and the story goes on. |  |
| 8 `night_over` | nolaw.murder=['done', 'broken', 'cody_down', 'no_cody'], !nolaw.earl_died=True, nolaw.earl={'not': "doctor's"} | A bad night at the Salt Creek. | Nothing more to do tonight. Sleep in a bed (a room upstairs at the Salt Creek, or home past the ford) and the story goes on. |  |
| 9 `morning` | nolaw.morning=True, !nolaw.sheriff=True | Morning. The sheriff's still at Doc's. | Stay about town. Doc will send if he's worse. |  |
| 10 `summoned` | nolaw.sheriff=dying | Doc's sent for me. The sheriff's sinking. | Go to Doc's, on Main Street, past the hotel. | Doc's been asking for you. His place is past the hotel, on Main Street. |
| 11 `sheriff_dead` | nolaw.sheriff=dead | The sheriff's dead. A sorrel horse, a white face, and one word: friend. | Funeral tomorrow, ten o'clock, at the graveyard up the hill past the church. |  |
| 12 `funeral_today` | nolaw.funeral_due=today, !nolaw.funeral=True; 5.0-11.5 h | They bury the sheriff today. | Ten o'clock, at the graveyard up the hill past the church. | Funeral's up at the graveyard. Past the church, on the hill. |
| 13 `baron_offer` | nolaw.offer_heard=True | At the grave the Baron offered for the widow's place. The only sweet water for miles. |  |  |
| 14 `buried` | nolaw.funeral=['attended', 'distance'] | We buried the sheriff up on the hill. | The day's my own. Sleep tonight, and see what tomorrow brings. |  |
| 15 `funeral_missed` | nolaw.funeral=missed | Missed the sheriff's burying. | The day's my own. Sleep tonight, and see what tomorrow brings. |  |
| 16 `doc_word` | nolaw.funeral=*, !nojustice.met=True, !nojustice.ending=True; 6.0-18.0 h; the day after | A new day. | Doc may have word. His place, on Main Street, from the middle of the morning. | Somebody's waiting on you at Doc's. Past the hotel. |
| 17 `trail` | nojustice.trail=hideout, nojustice.hideout={'not': 'fought'}, !nojustice.ending=True | Joe's read the trail to where they hole up. | Go with him. |  |
| 18 `fought` | nojustice.hideout=fought, !nojustice.ending=True | The hideout's taken. Kett's barred in the line shack. | Get him out of there. |  |
| 19 `kett_done` | nojustice.ending=* | Done with Kett. | Home, and sleep. |  |

The watch (in the book's corner): the hour to the nearest five minutes, as a man reads it ("twenty past ten in the morning").
