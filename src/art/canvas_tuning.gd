class_name CanvasTuning
extends Resource
## How a stretched canvas (StreetAwning, #2312) holds, tears, burns and comes to rest (config/canvas.tres).
## Cotton duck, 10 oz, some summers of sun in it. Time is game time; fire here runs to FireTuning's clock.

static var _t: CanvasTuning


static func t() -> CanvasTuning:
	if _t == null:
		_t = load("res://config/canvas.tres")
	return _t


## The sheet as it's worked out: this far between its points along it and down it (m), and kg a square metre.
@export var cell := 0.13
@export var slope_rows := 7
@export var valance_rows := 3
@export var density := 0.5
## ClothCore's numbers for it (its `tune`).
@export var substeps := 4
@export var limit_passes := 2
@export var bend_stiffness := 0.002
@export var damping := 1.6
@export var max_strain := 1.03
## It stops being worked out once its points' mean speed has been under `rest_speed` (m/s) this long (s), or
## after `awake_most` s whatever it's doing (nothing on it, no fire).
@export var rest_speed := 0.03
@export var rest_after := 0.5
@export var awake_most := 9.0

## What lands on it. It gives `give` N a metre it's pushed in (and `drag` N a m/s), and tears where what's on it
## pushes harder than `strength` N all told: a man's 785 N stood on it, or 40 kg let fall half a metre; 25 kg laid on
## it, it holds. Torn there it still takes `rip_drag` N off what goes through, over the tear.
@export var give := 3000.0
@export var drag := 60.0
@export var strength := 600.0
@export var rip_drag := 260.0
## A tear's reach each way from where it starts (m): along the cloth and down it, for the least and the
## hardest of them (`hard` J behind it); and never less than `tear_round` times what went through is round.
@export var tear_least := Vector2(0.36, 0.42)
@export var tear_most := Vector2(1.15, 0.95)
@export var hard := 1600.0
@export var tear_round := 1.7
## What gives round it: the lacing and the bar's seam pulled out this far each side of a tear (m, the hardest), and
## how much longer than its frame the cloth is once it's torn, and once it's down (a share: the slack it hangs in).
@export var pulls := 0.5
@export var slack_torn := 0.03
@export var slack_down := 0.07
## Its iron bends where something goes through by it: the front bar down this far (m), the least and the hardest, in
## a kink this wide each side (m). Dropped, it lands on a corner and folds: `falls_off` of its lacing gone.
@export var bend_least := 0.05
@export var bend_most := 0.3
@export var bend_wide := 0.95
@export var falls_off := 0.62
## Lighter than this (kg) a thing doesn't move it to be seen.
@export var seen_kg := 2.0

## A ball's hole against the ball (old duck stretched on iron splits round it), and what it costs a ball (J).
@export var hole_share := 1.9
@export var ball_cost := 2.0

## A blast (kPa at the cloth): it bellies from `blast_moves`, tears from `blast_tears`, once more for each
## `blast_tears` again, and goes off its lacing from `blast_strips`.
@export var blast_moves := 1.5
@export var blast_tears := 14.0
@export var blast_strips := 90.0

## Fire. Flame within `catch_reach` m for `catch_seconds` lights it (wet, it dries first: `wet_slows` times
## longer). The burning edge goes out at `burn_rate` m/s along it, `burn_up` times that up the slope, `burn_down`
## down it. Each of up to `flames` fires on the edge is FireSystem's (`small_fire`): `flame_radius` m, `flame_heat`
## times spilt oil's heat (half a kilo a square metre of cotton gone in a minute is most of a megawatt).
@export var catch_reach := 0.6
@export var catch_seconds := 2.5
@export var wet_slows := 6.0
@export var burn_rate := 0.045
@export var burn_up := 1.9
@export var burn_down := 0.75
@export var flames := 4
@export var flame_radius := 0.5
@export var flame_heat := 2.2
## Water: litres to put out a metre of burning edge; less holds it where it is this many seconds a litre.
@export var quench_litres := 1.2
@export var hold_seconds := 1.5
