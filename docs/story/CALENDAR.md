# The story on a calendar

**B is canon** (Sean, #2085, 2026-12-21: "1 B, 2 yes, 3 a, 4 yes"): day 1 is **Saturday 24 June 1882**, a
payday (No Law on payday night); every Saturday a payday; **Payday Night on Thursday 13 July** (canon's
Thursday train, the floor in the new moon's dark); **the Fourth on Tuesday 4 July** (day 11), Joe's rope
breaking out of it. **Built (#1832):** `Calendar` (`src/world/calendar.gd`, `config/calendar.json`): the
date, weekday and fixed days; the real 1882 sun and moon over the valley (`tools/calendar_sky.py`); the
town's day kinds by it; the clock's sky and the people's sight by it. Plans A, C and D below are kept
as the record of the choice, not built. Each beat's day is still par (W10): a mission keeps its rules,
and a slower player lands on a later week. The appointments (section 3) and the Fourth's day aren't
built yet. Canon wins where this differs (`CANON.md`).

**Built's numbers** (PyEphem, flat horizon, local mean time): day 1 sun 04:40 to 19:24, the moon past
its first quarter setting 00:24; full 30 June 22:57; new 14 July 23:50 (13 July's moon sets 18:07, lit
1 %); full 30 July 06:50.

**What a calendar can and can't do.** Canon W10 stays: no day count, nothing forces. So a date here is
one of three things:
- **a fixed date** the town keeps whatever Harlan does (the Fourth, a Saturday payday, Thursday's train);
- **a rule** on a mission ("the first Thursday after…", "a Saturday night", "not on a Sunday");
- **par**: the date it lands on if the player keeps pace. A slower player lands on a later week; the
  rules still hold.

The sun and moon are worked out for south-west Colorado (37.3° N, 107.9° W: the timetable's train
comes "in from Durango"), in the town's own local time (W6), from the real 1882 sky. Weekdays are
1882's. Sunset and "dark" (the end of dusk) are given to the minute.

## 1. What the story needs from the calendar

| Mission or set piece | Needs | Gap to what's before |
|---|---|---|
| **The sheriff on the road** (day 1) | Day, 10:00; Harlan's monthly supply day, so a day the shops are open | Starts the game |
| **No Law** (night 1) | Night; the murder from 22:00; a full room and a card game | Same day |
| The raid on Joe's camp (unseen) | The same night, after the murder; best in the dark | Same night |
| **The oath, the sheriff dies** (day 2) | Morning, 08:30 | Next morning |
| The saloon "louder than ever" (S9) | Night 2 | Same day |
| **The funeral** | 10:00; the day after he dies | +1 day |
| Earl's burial | 15:00; the day after the funeral | +1 day |
| **No Justice** | Daylight for the ride; no weekday | After the funeral |
| Kett on the platform (arrest ending) | A train day; "a couple of days" in the jail | +2 days, then the train |
| **The widow's place** | Daylight; "the Baron's man back twice since the funeral" | A few days after the funeral |
| **Joe on the rope** | A crowd in town | After No Justice, the rifle and (arrest) Kett's return |
| **Cody's arrest** | The saloon at night, full: the same room as night 1 | After the funeral |
| **The Water Tower** (Hold Him) | Night; the morning train to the county seat (no court on a Sunday) | The night after the arrest, or the next |
| Dig Him Up | Night, dark | After the funeral |
| **Buried Alive**, then **the Mentor** | A working shift (the mine works every day but Sunday) | After the badge |
| **The farmhouse** | The widow's store day (she doesn't come) | Any time after day 2 |
| An ordinary payday (S22) | A Saturday night at the Silver Spike | At least one before the floor |
| **Hell on Wheels** | **Thursday's train** (T8), the depot about 12:30 | Fixed: the first of three |
| **Payday Night and the floor** | That night (M17); the saw sold that morning, the stair climbed that afternoon; dark | Same day |
| **I Am the Law** | One day; the captain off the train; a shot at dusk; his wire that evening | Next day |
| **The Balcony Ambush** | Night; the girder men drinking on the hotel's gallery | "The night after" (clashes: U11) |
| **The Baron's Shipment** | A day the coach runs; unseen matters, so dark helps | After I Am the Law |
| **The Bridge Is Out** | The daily train, about 12:30 | "When the threads are ready" |
| **The Baron's house** | Night; the Sap is dug "in the nights between" | Several nights after the trestle |
| The paper, then the walk | The Clarion's day (weekly, Thursdays, on its card); the walk "a few days later" | About a week |
| The Opera House (#1938, after the slice) | A show night | Unplaced |
| Side missions (bounty, stage, store, fever house, dust storm…) | Fever House and the Night Meeting want night; the stage needs stage days (none are written) | Any time |

**No mission needs the moon.** The only word on it is DESIGN's "the gang raids on dark nights; a full
moon lets you see riders coming." So the moon is free to be the real one, and the calendar is picked
by what the real moon does to the nights that matter.

**The whole story at par is five weeks**: Act I about ten days, Act II a week, Act III two days, Act
IV about ten days, the paper and the walk a week on.

## 2. Three calendars

All three start on a **Saturday**, so they compare like for like: Harlan's monthly supply day is a
Saturday (the day farms came to town), night one is a payday night (which is why there's a trio, a
full room and money on Earl's table), day 2 is a Sunday (the town hears of the murder on the church
steps, a little wrong, W11), and the funeral is a Monday.

The same rules give every date:
- **Cody walks back in on the first Saturday night after the funeral**: a week to the night after he
  shot Earl, in the same room, on payday.
- **The Water Tower is that Sunday night**: no court on a Sunday, so he goes on Monday's morning train.
- **Kett goes on Thursday's train**: jailed Tuesday, taken on the platform Thursday, "a couple of days".
- **Hell on Wheels is the first Thursday after Act II's work is done**, and never before one
  ordinary payday has been played.
- **The burials after the floor are two days on at 15:00** (the rule already built, #1747), and the
  girder men drink on the gallery that Saturday night (this would settle U11: see question 3).

### B. Saturday 24 June 1882 (the first pick; see D)

```
JUNE-JULY 1882          sunset 19:25, dark 19:55
● full moon  ○ new moon  ◐ half
Sa 24 ◐ DAY 1. The road 10:00. No Law 22:00.
        Payday. Moon sets 00:25: the raid
        on Joe's camp comes in the dark after.
Su 25   The sheriff dies 08:30. Church at ten.
Mo 26   The funeral 10:00. The Baron's offer.
Tu 27   No Justice. Earl buried 15:00.
We 28   The widow's place (to Friday).
Th 29   Train: Kett taken on the platform.
Fr 30 ● Full moon.
Sa  1   Payday. Sun down the west end of Main
        Street 19:25, the full moon up the east
        end 19:46. Cody walks in: arrested.
Su  2   The Water Tower, by a bright moon.
Tu  4 ★ THE FOURTH OF JULY. Fireworks at dark
        (20:00), the moon not up till 21:46.
We 5 - We 12  Act II: Buried Alive, the Mentor,
        the farmhouse (Sa 8: she isn't at the
        store). Sa 8 an ordinary payday.
Th 13 ○ Hell on Wheels 12:30. Payday Night:
        the floor, in the dark of the moon.
Fr 14 ○ New moon. The captain's day.
Sa 15   The burials 15:00. The gallery.
Su 16 - We 19  The Shipment, on dark nights.
Th 20   The last train. The trestle.
Sa 22 ◐ The Baron's house (moon sets 22:57).
Th 27   The Clarion: what became of him.
Sa 29 ● The walk. Payday, full moon:
        five weeks to the night.
```

**Does well.** The Fourth falls on day 11, in the open part of Act I, when the town is whole and
Harlan is new to the badge. The creek is dropping week by week as the story's pressure rises (below).
The real moon does the staging: light on night one until half past midnight and dark for the raid;
a full moon up the street on the night Cody comes back; no moon at all when the floor falls and for
the unseen work on the coach; a full moon again for the last walk. The slice's "first payday on a
moonlit night" (#1832) is simply true. Guiteau is hanged in Washington on Friday 30 June, which
gives the Clarion its news from back East in week one.

**Does badly.** The nights are the year's shortest: dark from about 20:00 to 04:10, eight hours. The
cards' season words lean later ("eleven ounces now", three months after May; "not to be borne in
July"): about six lines would want a word changed before Person OK. Night one being a payday means
the player meets payday before an ordinary night.

### A. Saturday 17 June 1882

Every date above a week earlier, up to the Fourth. Night one is black (the moon two days old, down
by 20:53). Cody comes back Sa 24 June under a half moon; full moon Fr 30 June. **The Fourth is day
18**, between Act II and Act III: Hell on Wheels is Th 6 July, two days after it, and the floor falls
before the moon is up (it rises 22:56, on the wounded). The trestle Th 13 July, the house Sa 15 July
in the dark of the moon, the walk Sa 22 July.

**Does well.** The darkest first night; the Fourth as the calm before the Baron's two barrels, with
the band already in town; the creek at its highest at the start, so its fall shows most.
**Does badly.** The creek is still loud with snowmelt when the Baron makes his offer, so the motive
reads weaker on day 3; the shortest nights for the whole of Act I; the Fourth lands in the story's
busiest fortnight, and nothing of the story hangs on it.

### C. Saturday 15 July 1882

Night one is moonless (new moon the night before). Funeral Mo 17; Kett's platform Th 20; Cody Sa 22
(a half moon, down by 23:00); the rope about Tu 25; **Sa 29 July a payday under the full moon**; Hell
on Wheels Th 3 August (moon up 21:33); the trestle Th 10 August; the house Sa 12 August, the darkest
night of all (new moon the 13th); the walk Sa 19 August. Sunset moves from 19:21 to 18:48.

**Does well.** The creek is at its lowest and the heat at its worst from the first hour: the stakes
need no explaining. The cards' season words fit as written. The evenings visibly draw in. The finale
is fought in true dark. July's afternoon thunderheads would suit it, when weather is built.
**Does badly.** **No Fourth of July** (eleven days gone) and no holiday at all in its five weeks.
No moon on night one or through the first week, when the player is learning the town.

### D. Wednesday 28 June 1882: every mission by day (Sean, 2026-12-19: "plan out all of the missions by day")

Sean on B: "I don't think we have enough missions to make it 11 days for just the hanging." He's right:
B's rules leave blank days. D starts four days later, so the Fourth is **day 7** and **every day to the
end has something on it: 25 days**, then the paper and the walk. Night one is an ordinary Wednesday.
The fixed order is canon's; which day each open mission takes is this plan's (PROPOSED).

```
● full moon  ○ new moon  ◐ half
ACT I
 1 We 28 Jun   The road 10:00. No Law 22:00.
               The raid on Joe's camp.
 2 Th 29       The sheriff dies 08:30. Sworn in.
               The saloon louder than ever.
 3 Fr 30 ●     The funeral 10:00. The Baron's
               offer. Joe at the doctor's.
 4 Sa  1 Jul   No Justice: the camp, the hideout,
               the cabin. Payday, full moon.
 5 Su  2       The widow's place: the horse home,
               the rifle. (Night: Dig Him Up.)
 6 Mo  3       Train: Kett taken on the platform
               and let go. The store robbery.
 7 Tu  4 ★     THE FOURTH. The match, the oration.
               Evening: Joe on the rope.
ACT II
 8 We  5       Buried Alive.
 9 Th  6       The Mentor: sticks, lessons.
10 Fr  7       No Ticket (the Opera House).
11 Sa  8       The farmhouse (she isn't at the
               store). Payday: Cody walks back
               in and is arrested.
12 Su  9       Night: the Water Tower.
13 Mo 10       Cody's train. The small fights.
               Night: the Magazine.
14 Tu 11       Dry Creek.
15 We 12       Rourke's supper; Sarge's Stripes.
               Night: lanterns on the fill.
ACT III
16 Th 13 ○     Hell on Wheels 12:30.
               Payday Night: the floor.
17 Fr 14 ○     I Am the Law: the captain's day.
ACT IV
18 Sa 15       The burials 15:00.
               Night: the Balcony Ambush.
19 Su 16       The Assay. The coach is pitched.
20 Mo 17       The Baron's Shipment; the papers read.
21 Tu 18       The Powder: the gun battle at the
               mine. Night: The Box.
22 We 19       The charges set on the trestle.
23 Th 20       The Bridge Is Out 12:30.
24 Fr 21       The Sap dug by night.
25 Sa 22 ◐     Night: the Baron's house.
   Th 27       The Clarion: what became of him.
   Sa 29 ●     The walk. Payday, full moon.
```

**What it keeps from B:** the Fourth, the dropping creek, the full moon over the first payday (now the
night Harlan comes back from the cabin), no moon when the floor falls, the full moon for the walk.
**What it changes:** the rope is day 7, not 11. Kett sits Saturday to Monday ("a couple of days"). Cody
comes back on the second payday, after the rope, so Act II ends with the witness and the tank. The
sheriff dies on a Thursday, so the pay train and the Clarion come in on the day the town loses him.
**What it costs:** night one isn't a payday. Day 4 is long (No Justice, then payday). Earl is buried
at 15:00 on day 4 while Harlan is in the hills: nobody comes, as proposed.
**Added 2026-12-19** (MISSIONS, "Eight more mission ideas"; Sean: "those sound good"): days 10, 13, 14, 15, 19
and 21 now hold new missions; the six horses at the ford stay an appointment (the same night as the Magazine).
**Still floating** (any free evening, or after the slice): the Held Woman, the stage held up, the bounty, the
Kid wants out, Fever House, the Dust
Storm, the Cattle Drive, the Night Meeting, the Railhead, the Bank Robbery.
**A player who is slower** slips whole weeks, not days: the train and the floor wait for a Thursday.

### The water, by season

The snowmelt in this country peaks about the start of June. **Mid June:** the creek is still up and
brown, every ditch runs, and water looks plentiful. **Late June:** it clears and drops by the day;
the lower ditches begin to fail, and whoever's right is oldest gets the water (W2). **Mid July to
August:** it is ankle deep (W3), the Baron's cattle are on the upland with dry tanks, and the
widow's ditch is the only green in the east. Late June is the season in which the Baron stops being
patient: his offer at the grave comes the week the creek starts to fail.

### The Fourth of July (a Tuesday), in B

The town's biggest day, kept whatever the story's state: an anvil fired at sunrise (04:42), the
flag, a horse race down Main Street, the oration from the hotel's gallery at noon (the Baron's, on
his own building), a shooting match at marks (never animals, R2), supper, a dance, and powder fired
at dark. Harlan can shoot the match. The lean, for Sean (question 4): **the rope breaks out of it**.
At par Kett has been free since Thursday and is in the holiday crowd; Joe kills him on Main Street
in front of it; the mob has been drinking since noon. The Fourth, the oration and a lynching in one
day. Joe is nobody's prop in it: it is the same mission as written, given its crowd.

### What the calendar still can't settle (holes found, not picked)

- **The train's hours.** One westbound a day, the depot about 12:30 (the timetable); the cards also
  have a morning train, one before dawn (Hold Him) and one at seven in the evening; Kett and Cody
  both go "down the line", which needs an eastbound.
- **The stage** has no days or hours anywhere.
- **The Clarion** is weekly on Thursdays on its card; day 1's interview is "the next morning's
  paper", and #1748 builds a daily front page.
- **A wrecked train** leaves the line "out for days", yet the captain comes by train next morning.
- **The roster** has day 1 a Monday and payday each fortnight; it becomes the start's weekday and
  every Saturday. The book's "dark" is 18:00 to 06:00 all year; the real one is 19:55 to 04:10.

## 3. The town's own appointments (a first list, in B's dates)

Each is a plan somebody speaks of beforehand, with the day, the hour and the place in the words, and
the town keeps it whether Harlan comes or not (#1941). Each would be a line of data in the day book,
said only by those who'd know (#2078) and only while true (#2056). Nothing here is built, and no line
is written.

| # | When and where | Who, and what happens | If Harlan comes | Leads to |
|---|---|---|---|---|
| 1 | Tu 27 June, 15:00, the cemetery | The undertaker and his man bury Earl. Nobody else comes | He is the one mourner; the undertaker counts him, and the town hears | Life (S50) |
| 2 | Fr 30 June, evening, the New Occidental | The Friday game at Earl's table, his chair empty | He can take the chair; what the table says of Earl and Cody | Cody's return |
| 3 | Fr 30 June, after closing, the saloon's back door | The foreman pays the barkeep to be looking in his till on Saturday | He knows Cody is coming; the barkeep knows he knows, and sells that too | Cody's arrest |
| 4 | Sa 1 July, night, the church | The poor box is broken open while the town is at the saloons | He can catch the man, let him go or look away (L5) | Life, the law's verbs |
| 5 | Su 2 July, afternoon, the creek path | The bank's clerk walks out with the hotel's girl; he means to ask her | Nothing, unless he blunders in; a wedding to be spoken of, or not | Life |
| 6 | Mo 3 July, before the bank opens, the land office | The cashier hands the land agent the list of every note on creek-side ground | He has seen it change hands; the clerk's own copy can be asked for | The Baron and the water; evidence |
| 7 | Tu 4 July, all day, Main Street | The Fourth (above) | The match; the oration heard; the rope | The rope (question 4) |
| 8 | We 5 July and every Wednesday, late, the shed by the stock pens | Beef comes to the butcher at night, skinned, off the Baron's range | He sees whose wagon; the butcher's fear of him after | Evidence, small |
| 9 | Sa 8 July, evening, the Baron's town house | A supper: an Army officer among the covers. The housekeeper orders for six that morning | From the lane he sees Rourke before Payday Night (A2's planting) | Rourke; the letter |
| 10 | Sa 8 July, behind the Silver Spike | The faro dealer tells a night-shift miner how to clear his debt: leave the powder magazine's lock hanging on Monday night | He can stop it, take the miner in, or pay the thirty-four dollars | The Baron's powder (open) |
| 11 | Su 9 July, after church, the creek | The butcher's boy and the rancher's younger son meet to fight | A shake of the head ends it; unattended, one goes home bloody and the families harden | Life (L6) |
| 12 | Mo 10 July, after dark, the ford below town | Six fresh horses brought down and six sweated ones taken back, one a bald-faced sorrel | He sees the sorrel and who rides it; the baker has seen it too | The foreman (S40); Vaquero's Horses |
| 13 | We 12 July, night, the depot's tank | The section foreman's boy and the landlady's son lie on the tank roof to watch the train, and see lanterns on the fill to the west | He sees which rail; the section foreman can be warned | Hell on Wheels, a sixth way |
| 14 | Th 13 July, morning, the store and the hotel | A handsaw is sold; two men take the gallery-side rooms for a week, paid in gold | He can only be ready (C3 b) | Payday Night (S23) |
| 15 | Sa 15 July, 15:00, the cemetery | The floor's dead are buried together; the whole town on the hill | Who stands by him and who won't | The gallery that night |

Rules for all of them: an appointment that has lost its people doesn't happen, and the town says
why; one Harlan breaks up is spoken of the next morning, a little wrong; none waits for him.

## 4. For Sean

1. **The start:** D, Wednesday 28 June 1882 (the pick since Sean's note: a mission every day), B (Saturday
   24 June), A (17 June) or C (15 July)?
2. **Night one a payday** (day 1 a Saturday), or an ordinary night (day 1 Monday 26 June, the first
   payday then being Sa 1 July under the full moon)?
3. **Payday Night's day.** Canon has the pay on Thursday's train and the floor that night (T8, M17,
   B7), and you made every Saturday a payday. Lean, **(a)**: keep canon. That one Thursday the mine
   pays out the night the pay is saved, and it's the only Thursday payday; the captain is Friday; the
   burials and the girder men on the gallery are Saturday (which also settles U11). Or **(b)**: the
   pay train and the floor both move to a Saturday, the captain to Sunday.
4. **The Fourth:** does the rope break out of it (the lean), or is it the town's day and nothing else?
