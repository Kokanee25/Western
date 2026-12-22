class_name WeatherTuning
extends Resource
## `try weather`'s numbers (#1825; config/weather.tres). What each is drawn from, and the period's
## own figures, are in docs/briefs/weather.md. Hours are the game's clock's (a game hour is ~112 real
## seconds), seconds are real. All PROPOSED.

@export_group("How often")
## The first day that may bring weather: the story's first nights keep their own sky.
@export var first_day := 3
## Days from one thunderstorm to the next, shorter by `monsoon_share` once the rains set in (`monsoon_day`:
## the game's day 12, 5 July 1882), and how many of them come by night.
@export var storm_gap_days := Vector2(3.0, 5.0)
@export var monsoon_day := 12
@export var monsoon_share := 0.7
@export var night_share := 0.4
## Days from one dust storm to the next (about one a week: Sean's number, more than the record's).
@export var dust_gap_days := Vector2(6.0, 9.0)
## A storm this hard (0..1) or harder drops enough on the high ground to bring the creek down.
@export var flood_from := 0.72

@export_group("The storm")
## When it breaks over town (the clock) and how long it's on: by day and by night.
@export var day_start := Vector2(14.0, 17.0)
@export var night_start := Vector2(20.5, 22.5)
@export var day_hours := Vector2(1.2, 2.2)
@export var night_hours := Vector2(2.0, 3.5)
## Hours before it breaks that the cloud's seen building over the peaks.
@export var build_hours := 3.5
## Hours the sky takes to clear after.
@export var clear_hours := 1.5
## Rain at its height, mm an hour (soft storm, hard storm).
@export var rain_mm_h := Vector2(12.0, 55.0)
## Wind, m/s: an ordinary day's, the storm's gust front, a dust storm's.
@export var wind_calm := 2.0
@export var wind_storm := 14.0
@export var wind_dust := 19.0
## The way to the peaks the cloud builds on (a bearing: 0 north, 90 east; valley.json's La Platas are
## 285 to 330), how far off it starts and how far past town it ends (m).
@export var peaks_bearing := 305.0
@export var starts_m := 16000.0
@export var ends_m := 14000.0
## Cloud over the town: an ordinary day's, a building day's, the storm's.
@export var cover_clear := 0.3
@export var cover_storm := 1.0

@export_group("Lightning")
## Flashes a minute (real) from a hard storm at its height.
@export var flashes_a_minute := 7.0
## Flashes this far round the storm's middle (m), and how many of them reach the ground.
@export var flash_spread_m := 3500.0
@export var ground_share := 0.35
## Strokes in a flash, the gap between them (s) and how fast each one's light dies (s).
@export var strokes := Vector2i(2, 5)
@export var stroke_gap_s := Vector2(0.04, 0.09)
@export var stroke_fade_s := 0.035
## A flash's light on the ground: the sun's energy at the zenith is 1.6. Falls off past `flash_near_m`.
@export var flash_energy := 5.0
@export var flash_near_m := 1800.0
## The light's own colour (its channel is ~25,000 K, seen through rain).
@export var flash_colour := Color(0.60, 0.76, 1.0)
## The cloud lit from inside: its share of the flash and its colour. Kept under the picture's highlights: the
## grade (LightGrade) turns those to cream, and lightning's cloud is blue-white.
@export var flash_cloud := 0.3
@export var flash_cloud_colour := Color(0.42, 0.66, 1.0)
## How bright the channel itself is drawn.
@export var bolt_glow := 14.0
## Strikes in or by the town in one storm (a hard one), and how far round the crossroads they fall (m).
@export var town_strikes := Vector2i(0, 2)
@export var town_strike_m := 170.0
## Thunder carries this far (m).
@export var thunder_m := 16000.0

@export_group("Dust storm")
@export var dust_start := Vector2(11.0, 16.0)
@export var dust_hours := Vector2(0.8, 1.6)
## Sight in it (m): Sean's thirty feet.
@export var dust_sight_m := 9.0
## The dust's colour in the light.
@export var dust_colour := Color(0.66, 0.47, 0.29)

@export_group("The creek")
## Water at the fords (m): low water, and what a storm that just makes a flood and the hardest one add.
@export var low_water_m := 0.22
@export var flood_adds_m := Vector2(0.7, 1.6)
## Hours after the storm's height that the water comes down, to its crest, and to fall by two thirds.
@export var flood_lag_h := 0.8
@export var flood_rise_h := 0.5
@export var flood_fall_h := 4.0
## A ford this deep (m) is closed: a man's off his feet at the knee in fast water, a wagon floats at the hub.
@export var ford_closed_m := 0.6
## The current (m/s) at low water and at a metre deep.
@export var current_low := 0.5
@export var current_metre := 3.0

@export_group("The ground")
## Hours for the ground to dry.
@export var dry_hours := 5.0
## Rain (mm/h) that wets the ground through in a quarter of an hour, and over which blood and tracks wash out.
@export var wash_mm_h := 6.0

@export_group("The town")
## Rain (mm/h) and dust (0..1) that send people in.
@export var shelter_mm_h := 1.5
@export var shelter_dust := 0.25
## Of the men caught out, how many make for the saloon; the rest take the nearest porch or door.
@export var saloon_share := 0.6
## Hours before the rain that the washing's fetched in.
@export var washing_h := 0.35
## How loud thunder must be (metres off) for a horse to shy at it, and how far to start back hard.
@export var shy_m := 4000.0
@export var shy_hard_m := 900.0
