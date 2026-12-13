class_name NoiseLookTuning
extends Resource
## The dials of looking toward a noise (PlayerNoiseLook, #1868): what's loud enough to turn to, how
## long it's kept, how fast the view goes there and how far it closes in. `config/noise_look.tres`.

## A sound counts if it carries at least this far (m, Events.noise's `loudness`): a shot (350), a
## blast, a shout (45), breaking glass or timber, a door forced; not speech (14) or a footstep.
@export var loud_m := 25.0
## And only if you're within its carry (a share of it: at its very edge you'd barely hear it).
@export var heard_share := 0.9
## How long it's kept to look toward (s) once heard (#1869: 15 in config/noise_look.tres, as long as a
## line about it is up to be read and then some: at 6 the critic, reading "Hold Tab", was too late).
@export var remember_s := 6.0
## On screen if it's within this share of the half-view from the middle (and nothing's in the way).
@export var seen_share := 0.85
## How fast the view eases toward it (1/s; a turn's remaining angle goes as exp(-rate t)), and the
## fastest it turns (deg/s): a head turned, not a snap.
@export var turn_rate := 5.0
@export var turn_most := 240.0
## Within this (deg) it's on it: the slight zoom eases in.
@export var on_it_deg := 5.0
## The zoom: the view's FOV times this at its closest, eased in and out at `zoom_rate` (1/s).
@export var zoom := 0.82
@export var zoom_rate := 3.0

static var _t: NoiseLookTuning


static func t() -> NoiseLookTuning:
	if _t == null:
		_t = load("res://config/noise_look.tres") as NoiseLookTuning
		if _t == null:
			_t = NoiseLookTuning.new()
	return _t
