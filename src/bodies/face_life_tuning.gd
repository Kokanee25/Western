class_name FaceLifeTuning
extends Resource
## What a man with a talking face (tools/faces/talking_face.py) looks at and how his face answers
## what happens to him: FaceLife's numbers (config/face_life.tres). The looking itself, eyes first
## and the head after, and the ordinary blinks, are FaceGaze's (config/gaze.tres).

## How often he weighs what to look at (seconds), and how near the camera his face is worth it (m:
## further off nobody can see his eyes).
@export var pick_every := 0.25
@export var near_camera := 25.0
## How long he holds a look at someone before he may look elsewhere (seconds, low..high).
@export var hold := Vector2(1.2, 3.5)
## The chance, when a hold ends, that he glances off at nothing for a moment (seconds, low..high).
@export var glance_away := 0.3
@export var glance := Vector2(0.4, 1.1)
## With nobody to look at: his eyes wander ahead (degrees left/right, up/down), a new spot every so often.
@export var wander_yaw := 35.0
@export var wander_pitch := 8.0
@export var wander_every := Vector2(1.5, 4.0)
## Who draws his look: someone closer (per metre less, out to `interest_range`), the player, someone
## moving, someone just seen, and less the longer he's looked.
@export var interest_range := 15.0
@export var player_bonus := 2.0
@export var moving_bonus := 1.0
@export var new_bonus := 2.5
@export var bored_per_second := 0.4
## Someone talking within `talker_range` (m), seen or only heard, draws his look (#2127 step 4): they score up to
## `talker_bonus` more while the line lasts (all of it beside him, none at `talker_range`; `talker_aside` of it
## for a word said to another man, not the room) and bore him `talker_bored` as fast. A line to the room from
## within `talker_turn_range` breaks the look he's holding: his eyes go to them `talker_turn` seconds after it
## begins (low..high). Looking at the one talking he glances off `listening_glance` times as often; talking
## himself, `speaking_glance` times.
@export var talker_range := 8.0
@export var talker_turn_range := 3.5
@export var talker_aside := 0.5
@export var talker_turn := Vector2(0.2, 0.5)
@export var talker_bonus := 3.0
@export var talker_bored := 0.25
@export var listening_glance := 0.5
@export var speaking_glance := 1.3
## His breath in his face (#2127 step 4): his head lifts this many degrees with a breath in at rest, more
## the harder he breathes (what's over 1 of HumanBody.breath_now's effort, at most `breath_hard_most`);
## breathing hard his jaw and lips part this far (FaceSpeech's shapes) for each 1 over.
@export var breath_head := 0.35
@export var breath_hard_most := 2.5
@export var breath_jaw := 0.08
@export var breath_lips := 0.12
## What looking at nothing scores (with up to 0.5 more by chance): once he's looked his fill at
## someone (his score under this), he looks off a moment.
@export var nothing_score := 1.0
## A loud noise he hears (a shot, breaking glass or timber; a blast within twice this, m): he looks
## to it at once and starts (his brows up, a blink), and keeps looking there this long (seconds,
## low..high); a ball past his head (Events.near_miss) the same, at the shooter. A quieter sound
## (footsteps, a splash) only draws a look, when he's not holding one.
@export var startle_range := 40.0
@export var startle_look := Vector2(1.0, 2.2)
@export var startle_brows := 0.7
@export var startle_fade := 0.9
## Hurt: his felt pain (Physiology.felt_pain() over pain_faint, 0..1) drawn on his face, his eyes
## screwed up, brows down, a scowl, this much at the most. No wince on the hit itself (Sean,
## 2026-10-18: a ball that doesn't drop him gives no flinch or wince): pain arrives over a few
## seconds, and so does this.
@export var pain_grimace := 0.7
## Afraid (his brain's fear 0..1): wide eyes (brows up this much at full fear), blinks this many
## times as often, his look held this share as long (darting).
@export var fear_brows := 0.45
@export var fear_blink := 2.0
@export var fear_hold := 0.35
## Aiming: his eyes narrowed along the barrel, this much.
@export var aim_squint := 0.35
## Dead: his lids this far closed (they don't shut on their own), set over this long (seconds);
## out cold, this far.
@export var dead_lids := 0.65
@export var out_lids := 0.85
@export var lids_time := 0.6
## How fast an expression eases in and out (seconds).
@export var ease_time := 0.12
## The catchlight in a MetaHuman's eyes (EyeCatch, #2127): within `catch_near` (m) of the camera, looked for
## afresh every `catch_every` (seconds). `catch_gain` x the source's own strength at his face (none for a
## strength under `catch_least`, no more than `catch_most`), its shine `catch_specular` times that; the
## source brought down to `catch_rise_max` degrees over his eyes (under a brim), and in front of him
## (`catch_front`, the cosine from the way he faces). By day the open sky he can see: `catch_sky`.
@export var catch_near := 4.0
@export var catch_every := 0.25
@export var catch_gain := 0.18
@export var catch_least := 0.05
@export var catch_most := 1.6
@export var catch_specular := 6.0
@export var catch_rise_max := 20.0
@export var catch_front := 0.1
@export var catch_sky := 0.8
@export var catch_sky_colour := Color(0.93, 0.95, 1.0)
## The light his face gets back from what's round him (FaceLight, #2127 step 3), within `fill_near` (m) of the
## camera, looked for afresh every `fill_every` seconds, eased over `fill_ease` seconds. The fill: x the light on what's
## before him (`fill_gain`), the hue of what gives it back (`fill_tint`: 0 the lamp's, 1 the surface's too), `fill_neutral` of
## the way to white (a weak lamp-coloured light on skin goes crimson in his shade; the look bible's is umber),
## no more than `fill_drop_max` degrees off level (a broad source, not a footlight), at most `fill_most`,
## none under `fill_least`; the sky's own light on that spot by day, `fill_sky`. You, within `fill_you_near`:
## a man's front (`fill_you_area` m2, the colour of a coat and shirt).
@export var fill_near := 6.0
@export var fill_every := 0.5
@export var fill_ease := 0.35
@export var fill_gain := 0.5
@export var fill_tint := 0.15
@export var fill_neutral := 0.5
@export var fill_drop_max := 24.0
@export var fill_most := 0.5
@export var fill_least := 0.01
@export var fill_sky := 0.5
@export var fill_specular := 0.3
@export var fill_you_near := 2.5
@export var fill_you_area := 0.6
@export var fill_you_colour := Color(0.42, 0.36, 0.3)
## The rim: a lamp over `rim_behind` (the cosine) behind him as you look at him, its light at his head x this.
@export var rim_gain := 0.5
@export var rim_behind := 0.1
@export var rim_most := 1.5
@export var rim_specular := 0.35
