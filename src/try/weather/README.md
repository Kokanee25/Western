# `try weather`: thunderstorms, dust storms and the creek in flood (#1825)

Off unless `Try.on(&"weather")` (the options' "Try" box, the bridge's `try weather on`, `-- --try=weather`, or a build's
`try.cfg`). Off, nothing here is made, sight and light are the game's, and saves hold nothing of it. The research and
what was taken from it: `docs/briefs/weather.md`. Every number: `WeatherTuning` (`config/weather.tres`).

| File | What |
| --- | --- |
| `try_weather.gd` (`TryWeather`) | The hub, "Weather" under ValleyWorld: reads the plan ten times a second (`now`), throws the flashes, brings each its thunder when it's due, decides what a stroke hits and writes it down, the air's limit on sight, the save |
| `weather_plan.gd` (`WeatherPlan`) | What comes and when: a pure function of the clock and the seed, so sleeping through it or loading gives the same sky |
| `weather_strike.gd` (`WeatherStrike`) | The tall things about (roofs, trees), which one a stroke takes (the electrogeometric model: reach grows with height), its path |
| `weather_town.gd` (`WeatherTown`) | Men into the saloon, under a porch or in at a door while it lasts; horses shying; blood washed off open ground; who was in it, so who can speak of it |
| `weather_wash.gd` (`WeatherWash`) | The storekeeper's wife's washing, fetched in as the sky blackens |
| `weather_creek.gd` (`WeatherCreek`) | The water's height, the ford shut, the current on you, the way round by a bridge |
| `weather_sky.gd` (`WeatherSky`) | Drawn only, all made as the switch goes on so no storm waits on a shader: RealSky's cloud, the flash as a real shadow-casting light, the bolt, rain and splashes, dust as fog kept out of rooms, grit |
| `weather_sound.gd` (`WeatherSound`) | Rain, rain on a roof, wind; each thunder made from its own channel's path |
| `lines.json` | What's said (PROPOSED), through `Speech.say` |

## The interface

**The game calls in** (each does nothing with the switch off): `ValleyWorld._ready` (`fit`, `on_switch`);
`FolkDayBook.block_now` → `town.shelter`; `TownNews` (`weather`, `weather_to`, the kinds `storm`, `dust`, `flood`, `strike`);
`SightLight.range_of` and `Senses._look` read `SightLight.air_m`; `RideThere.ride_of` → `creek.way`; `SaveGame`'s `weather`
section; `Horse.shy`; `RealSky` (`cell`, `gloom`, `murk`, `flash`); the global shader values `weather_wet` and `weather_flash` (the valley's ground:
the rain on it, and the lit cloud its puddles mirror).

**It gives:** `Events.lightning_struck(at, info)`, info `{event, hours, at, what: roof|tree|ground, id (the structure's, "" else), h (m high), seen}`. That's the hook for
fire (#1129): nothing burns yet, the stroke is only logged (`strikes`, saved).

**To try it:** the test key Ctrl + , (comma) brings a storm, then a dust storm, the creek in flood, and clear; the bridge has `weather storm in=-0.5 hours=3 hard=1`, `weather dust`, `weather strike`,
`weather flash m=700`, `weather clear`, `weather` alone for what the sky's doing. `-- --weather-seed=N` picks the summer; `-- --weather=storm` (or `dust`)
has it on from the start, all day (the bench's).

Tests: `test_try_weather` (the rules), `test_try_weather_valley` (a storm, a dust storm, a flood and the talk after; one slept
through, the test key, the seed, the switch off mid-storm). Headless builds no sky or sound: nothing drawn or heard is tested.
