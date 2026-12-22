# Brief: weather that matters (#1825)

Summer thunderstorms, dust storms and the creek in flood, behind `try weather` (off by default). The part itself:
`src/try/weather/README.md`. The calendar is #1832's: late June to mid-July 1882, the start of the Colorado monsoon.

## Goal

Rare weather that changes how the evening plays: what can be seen, who's on the street, which way you can ride. Real light
and real sight, nothing laid over the picture; the town acts on it and only the men who were in it talk about it.

**Done looks like:** the switch off changes nothing; on, a test week with a storm, a dust storm and a flood keeps the rules
(`tests/test_try_weather*.gd`); inside the frame budget; a storm night over Main Street, a noon dust storm and the flooded
ford filmed in the valley, the storm night judged blind against the look bible.

## What the sources say

(†: seen only in a search result, the page itself being out of reach from here. Period text is from scans.)

**Thunderstorms**
- "Frequent thunder-showers, lasting seldom more than twenty minutes, in the summer afternoons" (1881: [Hayes, p. 192][hayes]).
  Lightning climbs from 11 am, peaks late in the afternoon and tapers through the evening ([climatology][ltg]†).
- A town at about our height (Salida, 7,084 ft): rain on 4.3 days in June and 8.3 in July, 0.12-0.16 in a wet day
  ([normals][sal]). Years differ: Gunnison had "showers in summer almost daily" in 1878, and 1879 and 1880 very dry ([Strahorn, p. 36][str]).
- What it looked like: "an indigo cloud, dense and square-fronted with rain, will march up from the valley" ([Ingersoll, 1883, p. 25][knock]);
  "a strange mist wall, which advanced as solid-fronted and steady and swift as an army" ([Jackson, 1878, p. 303][jack]).
- June 1882's top winds: 52 mph on the plains, 64 on Pikes Peak ([Signal Service, Monthly Weather Review, June 1882][june]). Hail on
  11 June, thirty minutes of 3/8 in stones, "breaking much window glass" (same).
- A flash is 3 or 4 strokes 40-50 ms apart, its channel blue-white ([lightning][lit]). Thunder is about 5 s a mile behind it
  ([thunder][thun]) and heard to about ten ([NWS][nwsth]†). Flashes a minute: sources differ, 2.4 to 10 ([NAP][nap]†, [EBSCO][ebsco]†).

**The creek**
- **A real one falls in the game's own fortnight.** Manitou, Saturday 1 July 1882: hail and "torrents of rain; bridges, fences, and trees
  were carried away" ([Monthly Weather Review, July 1882, p. 14][july]); the water came down the canyons "forming a wall eight feet high",
  over a mile of railway gone ([Daily Gazette, 3 July 1882][gaz]). At 4.31 that afternoon lightning struck the Pikes Peak station above it (same Review, p. 17).
- Mountain streams rise several feet in minutes ([NWS][nwsb]†), sometimes where no rain fell ([NWS][gjt]†). Cherry Creek, 1864: rain upstream in
  the afternoon, the crest at about 2 am, held till about 7 ([Flood Commission, pp. 12-13][cherry]).

**Dust**
- **No blinding dust storm in a Colorado mountain town in June or July was found.** The Signal Service's one for Colorado in June 1882 was on
  the plains (West Las Animas, the 29th, "violent dust storm from northwest", [p. 23][june]).
- The dust itself was everywhere: Leadville's streets "six inches deep in horrible dust" ([Hayes, p. 101][hayes]). A storm's outflow raises dust walls
  at 22-62 mph with little warning ([haboob][hab]), gone in about ten minutes ([NWS][tm]†). One lifting a dry street's dust is our inference, not a record.

**What people did**
- Took any roof: Jackson's party ran "all dripping, into a deserted log cabin" (pp. 303-304).
- Lightning in Denver was "magnificent and occasionally destructive" ([Ingersoll, 1885, p. 19][crest]); barns and houses "struck and burned" (the Reviews).
- Hail on a tin pan sent a pack mule "utterly crazy" ([Ingersoll, p. 42][knock]); cattle stampeded in storms ([Baillie-Grohman, 1882, p. 357][camps]).
- **Not found in a period source:** washing brought in, saloons filling, tracks washing out, town horses shying. These are Sean's and common sense.

## What we took from it, and where we didn't

| | Sources | The game (`config/weather.tres`) |
| --- | --- | --- |
| How often | a shower every 4-7 days | a storm every 3-5 days, oftener in July; none in the first two days |
| When | late afternoon, evening | most from 2 to 7 pm; two in five at night (**ours**, so the evenings get some) |
| How long | 20-30 min a cell | longer (**ours**: at 45 real minutes a day, 20 minutes of rain would pass in 40 seconds) |
| Flashes | 2.4-10 a minute | 7 real minutes' worth at the height, so the thunder's delay can be counted |
| Flood | hours after, rises in minutes | only after a hard storm; up fast, down over hours |
| Dust | not recorded up here | about one a week, 9 m of sight (**Sean's**, #1825) |

[hayes]: https://archive.org/stream/newcoloradoands00hayegoog/newcoloradoands00hayegoog_djvu.txt
[ltg]: https://www.weather.gov/media/pub/pdf/Lightning/PDFs/2019-JOM4_Colorado_lightning_climo.pdf
[str]: https://archive.org/stream/gunnisonsanjuanl00strarich/gunnisonsanjuanl00strarich_djvu.txt
[june]: https://archive.org/stream/sim_monthly-weather-review_1882-06_10/sim_monthly-weather-review_1882-06_10_djvu.txt
[july]: https://archive.org/stream/sim_monthly-weather-review_1882-07_10/sim_monthly-weather-review_1882-07_10_djvu.txt
[sal]: https://en.wikipedia.org/wiki/Salida,_Colorado
[knock]: https://archive.org/stream/knockingroundroc00inge/knockingroundroc00inge_djvu.txt
[jack]: https://archive.org/stream/bitsoftravelatho00jackuoft/bitsoftravelatho00jackuoft_djvu.txt
[nap]: https://books.nap.edu/read/898/chapter/16
[ebsco]: https://www.ebsco.com/research-starters/earth-and-atmospheric-sciences/lightning-strikes
[lit]: https://en.wikipedia.org/wiki/Lightning
[thun]: https://en.wikipedia.org/wiki/Thunder
[nwsth]: https://www.weather.gov/safety/lightning-science-thunder
[gaz]: https://www.loc.gov/resource/sn82014805/1882-07-03/ed-1/?sp=1
[cherry]: https://archive.org/stream/reportofcherrycr00denv/reportofcherrycr00denv_djvu.txt
[crest]: https://archive.org/stream/crestofcontinent00ingeuoft/crestofcontinent00ingeuoft_djvu.txt
[nwsb]: https://webarchive.library.unt.edu/eot2008/20090506025304/http://www.crh.noaa.gov/bou/awebphp/Flash_Flood_Mountains.php
[gjt]: https://weather.gov/gjt/WedFloodFire2022
[camps]: https://archive.org/stream/campsinrockiesbe00bail/campsinrockiesbe00bail_djvu.txt
[hab]: https://en.wikipedia.org/wiki/Haboob
[tm]: https://www.weather.gov/media/wrh/online_publications/TMs/TM-290.pdf
