# The social lab: a week in Salt Creek (seed 1)

Each day in plain words: what went wrong first, then what happened, what spread to whom, whose view of Harlan moved, and what was said where. Harlan is the lab's stand-in player (README.md).

## Day 1 (ordinary)
**Wrong:** 22.50 liveryman, indoors at livery 55 m off, hears nothing of cody's shots (a man on the book has no Senses); 22.50 landlady, indoors at hotel 40 m off, hears nothing of cody's shots (a man on the book has no Senses); 22.50 townsman, indoors at hotel 40 m off, hears nothing of cody's shots (a man on the book has no Senses); 22.50 town_drunk, indoors at livery 55 m off, hears nothing of cody's shots (a man on the book has no Senses)
Harlan: 5:00 lot:hotel, 7:00 lot:livery, 9:00 lot:barber, 11:00 lot:blacksmith, 14:00 lot:saloon, 16:00 lot:undertaker, 17:00 lot:blacksmith, 19:00 lot:doctor, 21:00 lot:hotel, 22:00 lot:barber, 1:00 hall:saloon, 2:00 away, 3:00 hall:saloon.
- 07.25 Harlan: draw drifter at lot:livery: answered by regard
- 09.00 the story: the_sheriff (sheriff.answer=True, sheriff.blood_loss=True, sheriff.care=good, sheriff.packed=True, sheriff.shook=True)
- 22.50 the story: no_law_night (nolaw.carried_earl=yes, nolaw.earl=undertaker, nolaw.earl_died=True, nolaw.followed=True, nolaw.murder=done, nolaw.seen_from=table, nolaw.witnessed=True)
- 22.50 cody fired 1 at earl (killed): 6 saw, 8 heard
- 22.50 Harlan: grabbed_cody at hall:saloon: answered by news
- 42 lines said in Harlan's hearing (hall:saloon 29, lot:livery 10, lot:saloon 2, lot:blacksmith 1).
  - 08.00 liveryman at lot:livery to drifter: "Man from the J-Bar was in asking for a hand. Forty and found." (heard.morgan_tree.1)
  - 08.00 drifter at lot:livery to liveryman: "He ask had I a saddle?" (heard.morgan_tree.2)
  - 08.00 liveryman at lot:livery to drifter: "First thing." (heard.morgan_tree.3)
  - 08.00 drifter at lot:livery to liveryman: "Well. That's that." (heard.morgan_tree.4)
  - 08.00 liveryman at lot:livery to drifter: "There's an old Morgan tree in the harness room. Horn's cracked. I been meaning to burn it." (heard.morgan_tree.5)
  - 08.00 drifter at lot:livery to liveryman: "Don't burn it yet." (heard.morgan_tree.6)
  - 08.25 liveryman at lot:livery to drifter: "Fork the far stalls first. They been standing in it." (heard.far_stalls.1)
  - 08.25 drifter at lot:livery to liveryman: "Forty forkfuls buys me the loft. That's what you said." (heard.far_stalls.2)
  - 08.25 liveryman at lot:livery to drifter: "The bay's been at the mash. It'll be more'n forty." (heard.far_stalls.3)
  - 08.25 drifter at lot:livery to liveryman: "I figured it would." (heard.far_stalls.4)
  - 14.00 drifter at lot:saloon to harlan: "Sun's warm. Wall's warm. I'm not moving." (drifter.lean)
  - 15.50 loudmouth at lot:saloon to town_drunk: "I'll tell you what this town needs. A second saloon." (chat.loud)
  - 17.00 smith at lot:blacksmith to harlan: "Stand off the anvil. I don't want to burn you." (smith.work)
  - 19.75 liveryman at hall:saloon to harlan: "Evening." (town.evening)
  - ... 28 more (people.md)

## Day 2 (ordinary)
Harlan: 5:00 away, 6:00 hall:saloon, 8:00 away, 11:00 lot:jail, 14:00 away, 18:00 lot:general_store, 22:00 hall:saloon, 3:00 away.
- 07.75 Harlan: shove storekeeper at lot:general_store: answered by spoke, news, regard
- 08.00 the story: no_law_day (nolaw.accepted=True, nolaw.acting=True, nolaw.deputy=True, nolaw.morning=True, nolaw.revolver=given, nolaw.sheriff=dead)
- the news went round: loudmouth told storekeeper (record 1); storekeeper told store_wife (record 1); storekeeper told loudmouth (record 3); townsman told churchman (record 1); loudmouth told townsman (record 2); townsman told churchman (record 2); loudmouth told townsman (record 3); townsman told churchman (record 3); loudmouth told storekeeper (record 2); townsman told store_wife (record 2); drifter told town_drunk (record 1); drifter told town_drunk (record 2) and 14 more
- views of Harlan moved: storekeeper wary to cold
- 101 lines said in Harlan's hearing (hall:saloon 94, lot:general_store 7).
  - 07.75 storekeeper at lot:general_store to harlan: "Here, now. Leave me be." (react.shove)
  - 07.75 store_wife at lot:general_store to harlan: "Leave him be, mister." (react.shove.woman)
  - 07.75 storekeeper at lot:general_store to harlan: "We're shut." (day.shut)
  - 07.75 storekeeper at lot:general_store to store_wife: "It'll be on Thursday's cars, I reckon. If the cars... Now, it's my notion that railroad never..." (heard.lamp_wick.1)
  - 07.75 store_wife at lot:general_store to storekeeper: "Amos. The man asked for lamp wick." (heard.lamp_wick.2)
  - 07.75 storekeeper at lot:general_store to store_wife: "I was coming to the wick." (heard.lamp_wick.3)
  - 18.00 storekeeper at lot:general_store to harlan: "You went for Cody, by the street. Bare hands. I never seen the like. That's what the loudmouth says, anyhow." (news.night)
  - 22.00 miner at hall:saloon to harlan: "You went for Cody, right here. Bare hands. I never seen the like." (news.night)
  - 22.00 rancher at hall:saloon to miner: "My younger boy wants to go on the railroad. A brakeman." (heard.brakeman.1)
  - 22.00 miner at hall:saloon to rancher: "How old is he?" (heard.brakeman.2)
  - 22.00 rancher at hall:saloon to miner: "Nineteen. Eusebio." (heard.brakeman.3)
  - 22.00 miner at hall:saloon to rancher: "I were five year under ground by that. You'll not keep him, if he's set." (heard.brakeman.4)
  - 22.00 rancher at hall:saloon to miner: "No. His mother thinks I can. She has me talk to him every Sunday, and he listens, he's a good boy. And Monday he's down at the depot again." (heard.brakeman.5)
  - 22.25 barkeep at hall:saloon to saloon_girl: "Beer's warm. Ice wagon never came." (chat.bar)
  - ... 87 more (people.md)

## Day 3 (ordinary)
**Wrong:** heard_twice: harlan heard chat.preacher twice today (now from townsman at lot:hotel, first from loudmouth at 14.25); heard_twice: liveryman heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25); heard_twice: loudmouth heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25); heard_twice: harlan heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25); heard_twice: liveryman heard chat.reply.heard twice today (now from miner at hall:saloon, first from loudmouth at 14.50); heard_twice: harlan heard chat.reply.heard twice today (now from miner at hall:saloon, first from loudmouth at 14.50); heard_twice: liveryman heard chat.reply.know twice today (now from loudmouth at hall:saloon, first from smith at 15.75); heard_twice: town_drunk heard chat.reply.know twice today (now from loudmouth at hall:saloon, first from smith at 15.75)
Harlan: 5:00 lot:bakery, 6:00 lot:livery, 8:00 lot:undertaker, 9:00 lot:hardware, 10:00 away, 11:00 hall:saloon_annex, 13:00 lot:saloon, 14:00 lot:livery, 17:00 lot:saloon, 19:00 lot:hotel, 20:00 lot:livery, 21:00 hall:saloon.
- 10.50 the story: funeral (nolaw.funeral=missed, nolaw.funeral_due=today, nolaw.offer_heard=True)
- the news went round: storekeeper told loudmouth (record 3); loudmouth told storekeeper (record 1); storekeeper told store_wife (record 1); loudmouth told townsman (record 2); loudmouth told townsman (record 3); townsman told churchman (record 1); townsman told churchman (record 2); loudmouth told storekeeper (record 2); townsman told store_wife (record 2); drifter told town_drunk (record 1); drifter told town_drunk (record 2); loudmouth told town_drunk (record 3) and 14 more
- 156 lines said in Harlan's hearing (hall:saloon 114, lot:livery 25, lot:saloon 10, lot:hotel 7).
  - 06.00 liveryman at lot:livery to harlan: "Deputy, is it. Well." (deputy.first)
  - 13.00 loudmouth at lot:saloon to harlan: "You went for Cody, right here. Bare hands. I never seen the like." (news.night)
  - 13.50 loudmouth at lot:saloon to town_drunk: "I'll tell you what this town needs. A second saloon." (chat.loud)
  - 14.00 liveryman at lot:livery to harlan: "You went for Cody, by the street. Bare hands. I never seen the like. The drifter told me." (news.night)
  - 14.00 loudmouth at lot:livery to liveryman: "A mule! I wouldn't give you one yoke of oxen for a barn full of mules." (heard.ox_or_mule.1)
  - 14.00 liveryman at lot:livery to loudmouth: "Nobody's asked for an ox in this town since the cars come." (heard.ox_or_mule.2)
  - 14.00 loudmouth at lot:livery to liveryman: "An ox don't spook, and you can eat him after!" (heard.ox_or_mule.3)
  - 14.00 liveryman at lot:livery to loudmouth: "Get off my bench." (heard.ox_or_mule.4)
  - 14.25 loudmouth at lot:livery to townsman: "Preacher's coming through next month, if he don't get lost again." (chat.preacher)
  - 14.25 townsman at lot:livery to loudmouth: "Might be, might be." (chat.reply.could)
  - 14.25 townsman at lot:livery to liveryman: "A buggy, Friday, should my gentleman come. I'd settle after." (heard.buggy.1)
  - 14.25 liveryman at lot:livery to townsman: "After what?" (heard.buggy.2)
  - 14.25 townsman at lot:livery to liveryman: "After the sale." (heard.buggy.3)
  - 14.25 liveryman at lot:livery to townsman: "Dollar a day, paid before. And the mare's got a splint coming, so you'll walk her." (heard.buggy.4)
  - ... 142 more (people.md)

## Day 4 (ordinary)
**Wrong:** heard_twice: harlan heard chat.preacher twice today (now from fiddler at hall:saloon, first from barkeep at 13.00); heard_twice: harlan heard chat.reply.heard twice today (now from fiddler at hall:saloon, first from barkeep at 12.25); heard_twice: barkeep heard chat.reply.know twice today (now from miner at hall:saloon, first from townsman at 13.00); heard_twice: harlan heard chat.reply.know twice today (now from miner at hall:saloon, first from townsman at 13.00); heard_twice: barkeep heard chat.reply.could twice today (now from fiddler at hall:saloon, first from drifter at 11.50); heard_twice: harlan heard chat.reply.could twice today (now from fiddler at hall:saloon, first from drifter at 11.50); 6.00 landlady has been told record 1 (killing) afresh on three days: small news fades overnight and its witness tells it again; 6.00 townsman has been told record 1 (killing) afresh on three days: small news fades overnight and its witness tells it again; 7.00 landlady has been told record 2 (rough) afresh on three days: small news fades overnight and its witness tells it again; 7.00 liveryman has been told record 1 (killing) afresh on three days: small news fades overnight and its witness tells it again
Harlan: 5:00 lot:hotel, 6:00 lot:bakery, 11:00 hall:saloon, 16:00 lot:barber, 17:00 lot:undertaker, 18:00 away, 19:00 hall:saloon, 20:00 lot:hotel, 0:00 hall:saloon.
- 11.00 the story: no_justice_camp (nojustice.camp=True, nojustice.costume=True, nojustice.knew_the_way=True, nojustice.met=True, nojustice.trail=hideout)
- 16.75 Harlan: shove miner at hall:saloon: answered by spoke, news, regard
- the news went round: storekeeper told loudmouth (record 3); loudmouth told storekeeper (record 1); storekeeper told store_wife (record 1); loudmouth told townsman (record 2); loudmouth told townsman (record 3); townsman told churchman (record 1); townsman told churchman (record 2); townsman told churchman (record 3); loudmouth told storekeeper (record 2); townsman told store_wife (record 2); drifter told town_drunk (record 1); drifter told town_drunk (record 2) and 22 more
- views of Harlan moved: miner wary to cold
- 104 lines said in Harlan's hearing (hall:saloon 104).
  - 11.00 barkeep at hall:saloon to harlan: "You laid hands on Cody, right here, and him with his iron out. Brave or a fool, I ain't decided." (news.night)
  - 11.50 barkeep at hall:saloon to drifter: "Beer's warm. Ice wagon never came." (chat.bar)
  - 11.50 drifter at hall:saloon to barkeep: "Hm. Could be." (chat.reply.could)
  - 11.50 barkeep at hall:saloon to drifter: "You drinking, Wiley, or leaning?" (heard.leaning.1)
  - 11.50 drifter at hall:saloon to barkeep: "I got a nickel. I was working up to it." (heard.leaning.2)
  - 11.50 barkeep at hall:saloon to drifter: "Work up to it off the varnish. That top come from St. Louis." (heard.leaning.3)
  - 11.50 drifter at hall:saloon to barkeep: "Beer, then. Slow as you like." (heard.leaning.4)
  - 12.25 drifter at hall:saloon to barkeep: "I'll take any work going. Fences, horses, anything." (chat.drifter)
  - 12.25 barkeep at hall:saloon to drifter: "That's not how I heard it." (chat.reply.heard)
  - 13.00 barkeep at hall:saloon to townsman: "Church roof wants fixing before the snow." (chat.preacher)
  - 13.00 townsman at hall:saloon to barkeep: "You're telling me." (chat.reply.know)
  - 13.00 townsman at hall:saloon to barkeep: "You wouldn't want a lot? Fifty feet on Main. The west end." (heard.a_lot.1)
  - 13.00 barkeep at hall:saloon to townsman: "Depot's at the east end, Mr. Peck." (heard.a_lot.2)
  - 13.00 townsman at hall:saloon to barkeep: "The company may yet see reason. I calculate... A siding, at the least." (heard.a_lot.3)
  - ... 90 more (people.md)

## Day 5 (ordinary)
Harlan: 5:00 lot:saloon, 8:00 lot:livery, 9:00 lot:undertaker, 12:00 lot:general_store, 13:00 lot:hotel, 14:00 away, 15:00 lot:blacksmith, 16:00 away, 18:00 hall:saloon, 0:00 lot:blacksmith.
- 09.00 the story: no_justice_hideout (nojustice.crew=True, nojustice.hideout=fought, nojustice.joe=True, nojustice.kett=dead_inside, nojustice.seen=True, nojustice.started=True)
- the news went round: storekeeper told loudmouth (record 3); loudmouth told storekeeper (record 1); storekeeper told store_wife (record 1); loudmouth told townsman (record 2); loudmouth told townsman (record 4); townsman told churchman (record 1); townsman told churchman (record 2); townsman told churchman (record 4); loudmouth told storekeeper (record 2); townsman told storekeeper (record 4); loudmouth told store_wife (record 2); storekeeper told townsman (record 3) and 23 more
- views of Harlan moved: doctor wary to warm
- 123 lines said in Harlan's hearing (hall:saloon 111, lot:livery 11, lot:general_store 1).
  - 08.00 liveryman at lot:livery to harlan: "He's gone. This morning." (sheriff.gone)
  - 08.00 liveryman at lot:livery to drifter: "Fork the far stalls first. They been standing in it." (heard.far_stalls.1)
  - 08.00 drifter at lot:livery to liveryman: "Forty forkfuls buys me the loft. That's what you said." (heard.far_stalls.2)
  - 08.00 liveryman at lot:livery to drifter: "The bay's been at the mash. It'll be more'n forty." (heard.far_stalls.3)
  - 08.00 drifter at lot:livery to liveryman: "I figured it would." (heard.far_stalls.4)
  - 08.25 liveryman at lot:livery to drifter: "Man from the J-Bar was in asking for a hand. Forty and found." (heard.morgan_tree.1)
  - 08.25 drifter at lot:livery to liveryman: "He ask had I a saddle?" (heard.morgan_tree.2)
  - 08.25 liveryman at lot:livery to drifter: "First thing." (heard.morgan_tree.3)
  - 08.25 drifter at lot:livery to liveryman: "Well. That's that." (heard.morgan_tree.4)
  - 08.25 liveryman at lot:livery to drifter: "There's an old Morgan tree in the harness room. Horn's cracked. I been meaning to burn it." (heard.morgan_tree.5)
  - 08.25 drifter at lot:livery to liveryman: "Don't burn it yet." (heard.morgan_tree.6)
  - 12.00 loudmouth at lot:general_store to harlan: "That was you, shoving the miner about, by the street." (news.rough)
  - 18.00 barkeep at hall:saloon to harlan: "You put hands on the miner, right here. I don't forget a thing like that." (news.rough)
  - 19.00 barkeep at hall:saloon to town_drunk: "Beer's warm. Ice wagon never came." (chat.bar)
  - ... 109 more (people.md)

## Day 6 (ordinary)
**Wrong:** slot_blank: doctor said news.night with a slot filled with nothing: "The  went for Cody bare-handed, by the street. Cody near shot him for it. That's what the hotel's landlady says, anyhow."; 8.00 landlady has been told record 4 (rough) afresh on three days: small news fades overnight and its witness tells it again; 9.00 drifter has been told record 4 (rough) afresh on three days: small news fades overnight and its witness tells it again; 9.00 townsman has been told record 4 (rough) afresh on three days: small news fades overnight and its witness tells it again; 10.00 storekeeper has been told record 4 (rough) afresh on three days: small news fades overnight and its witness tells it again
Harlan: 5:00 lot:wagonwright, 6:00 away, 9:00 lot:doctor, 12:00 lot:general_store, 14:00 lot:hotel, 16:00 lot:general_store, 21:00 away, 23:00 lot:livery, 2:00 hall:saloon, 4:00 lot:carpenter.
- 09.00 the story: no_justice_cabin (nojustice.answer=True, nojustice.bodies=left, nojustice.camp_trust=True, nojustice.ending=arrest, nojustice.jail=in, nojustice.joe_saw=True, nojustice.joe_trust=True, nojustice.kett_saw_joe=True)
- 01.50 Harlan: draw loudmouth at hall:saloon: answered by spoke, regard
- the news went round: storekeeper told loudmouth (record 3); loudmouth told storekeeper (record 1); storekeeper told store_wife (record 1); loudmouth told townsman (record 2); loudmouth told townsman (record 4); townsman told churchman (record 1); townsman told churchman (record 2); townsman told churchman (record 4); loudmouth told storekeeper (record 2); townsman told storekeeper (record 4); loudmouth told store_wife (record 2); storekeeper told townsman (record 3) and 23 more
- views of Harlan moved: miner cold to wary; rancher wary to warm; drifter wary to warm; fiddler wary to warm; pianist wary to warm; storekeeper cold to wary; liveryman wary to warm; smith wary to warm; landlady wary to warm; churchman wary to warm; saloon_girl wary to warm; townsman wary to warm; undertaker wary to warm
- 54 lines said in Harlan's hearing (lot:hotel 25, hall:saloon 19, lot:general_store 9, lot:doctor 1).
  - 09.00 doctor at lot:doctor to harlan: "He's gone. This morning." (sheriff.gone)
  - 12.00 loudmouth at lot:general_store to harlan: "You put hands on the storekeeper, right here. I don't forget a thing like that. I had it from the storekeeper." (news.rough)
  - 13.00 store_wife at lot:general_store to storekeeper: "The Pratt girl's walking out with the bank clerk." (chat.woman)
  - 13.00 storekeeper at lot:general_store to store_wife: "Might be, might be." (chat.reply.could)
  - 13.00 storekeeper at lot:general_store to store_wife: "It'll be on Thursday's cars, I reckon. If the cars... Now, it's my notion that railroad never..." (heard.lamp_wick.1)
  - 13.00 store_wife at lot:general_store to storekeeper: "Amos. The man asked for lamp wick." (heard.lamp_wick.2)
  - 13.00 storekeeper at lot:general_store to store_wife: "I was coming to the wick." (heard.lamp_wick.3)
  - 13.25 store_wife at lot:general_store to storekeeper: "Hens have stopped laying. It's the heat." (chat.woman2)
  - 13.25 storekeeper at lot:general_store to store_wife: "I heard different." (chat.reply.heard)
  - 14.00 doctor at lot:hotel to harlan: "The  went for Cody bare-handed, by the street. Cody near shot him for it. That's what the hotel's landlady says, anyhow." (news.night)
  - 15.00 doctor at lot:hotel to townsman: "You're favoring that side, Mr. Peck." (heard.liver.1)
  - 15.00 townsman at lot:hotel to doctor: "It's nothing. The hotel's beds." (heard.liver.2)
  - 15.00 doctor at lot:hotel to townsman: "It's not the bed. Come by at four and I'll look at it. There's no charge for looking." (heard.liver.3)
  - 15.00 townsman at lot:hotel to doctor: "I have an engagement at four. I may have." (heard.liver.4)
  - ... 40 more (people.md)

## Day 7 (sunday)
**Wrong:** 10.00 doctor has been told record 4 (rough) afresh on three days: small news fades overnight and its witness tells it again
Harlan: 5:00 lot:undertaker, 8:00 lot:hardware, 9:00 hall:saloon, 12:00 away, 15:00 lot:jail, 17:00 lot:doctor, 18:00 away, 19:00 lot:hardware, 20:00 away, 23:00 hall:saloon, 1:00 lot:blacksmith, 2:00 lot:saloon, 4:00 lot:blacksmith.
- 02.75 incident: incident, town_drunk; 0 saw it; THE NEWS HAS NOTHING OF IT
- the news went round: drifter told barkeep (record 3); drifter told liveryman (record 2); drifter told liveryman (record 4); loudmouth told town_drunk (record 1); drifter told liveryman (record 3); drifter told loudmouth (record 3); townsman told doctor (record 3); townsman told town_drunk (record 2); loudmouth told town_drunk (record 4); loudmouth told town_drunk (record 3); drifter told saloon_girl (record 4); town_drunk told saloon_girl (record 3) and 7 more
- 43 lines said in Harlan's hearing (hall:saloon 43).
  - 23.00 miner at hall:saloon to harlan: "He's gone. This morning." (sheriff.gone)
  - 23.00 miner at hall:saloon to barkeep: "Ground's talking in the east drift again. All night shift she were at it." (heard.drift.1)
  - 23.00 barkeep at hall:saloon to miner: "Talking how?" (heard.drift.2)
  - 23.00 miner at hall:saloon to barkeep: "Little cracks. Like a man's knuckles. Timber man says 'tis only settling." (heard.drift.3)
  - 23.00 barkeep at hall:saloon to miner: "Well. He'd know, I guess." (heard.drift.4)
  - 23.00 miner at hall:saloon to barkeep: "He goes up to grass at ten every morning. I couldn't tell 'ee what he knows." (heard.drift.5)
  - 23.25 saloon_girl at hall:saloon to fiddler: "The piano man's sweet on the landlady. Don't say I told you." (chat.girl)
  - 23.25 fiddler at hall:saloon to saloon_girl: "Hm. Could be." (chat.reply.could)
  - 23.25 miner at hall:saloon to barkeep: "Same again, my son. It do lay the dust." (heard.dust.1)
  - 23.25 barkeep at hall:saloon to miner: "That's your fourth, Jory." (heard.dust.2)
  - 23.25 miner at hall:saloon to barkeep: "Is it? I'd lost the count. Go on, then." (heard.dust.3)
  - 23.50 fiddler at hall:saloon to saloon_girl: "Lost four dollars to Earl last night. Four!" (chat.cards)
  - 23.50 saloon_girl at hall:saloon to fiddler: "Well, I never." (chat.reply.woman)
  - 23.50 saloon_girl at hall:saloon to rancher: "Don Anselmo. You'll want nothing from me, same as ever." (heard.nothing_from_me.1)
  - ... 29 more (people.md)
