class_name LibraryMotion
extends RefCounted
## A man moved by library clips (issues #529, #539; `Settings.library_motion`, off in the game until
## Sean passes them): since #539 real people from CMU's motion-capture database (the free packs'
## cartoon clips didn't pass), retargeted onto our 17 segments
## (`tools/blender/library_motion.py`, `assets/animations/library/`, its manifest). The body picks
## the clip by its own state, never a brain's say: walking, running, backing or sidestepping by the
## way his feet take him, crouched, aiming, standing about; a hit he stays up from plays a small
## reaction on top (its own switch, `hits`). One a man (HumanBody._lib), worked out in his pose's
## maths (on a worker with PeopleTick: his own data and the clips, loaded beforehand on the main
## thread, only).
##
## What the clip has of him by his pose (`mask_for`): standing easy, all of him; aiming, his legs
## and his free arm only (the shot leaves down the gun's own barrel, `hand.barrel()`, so his gun arm
## and the trunk it hangs from stay the pose's aim; the procedural aim and recoil on top as
## before); crouched, all but his gun arm; his hands up, bound, clutching, wincing, shoving, his
## legs and hips while he walks. Down, getting up, stumbling, dragged, sat, lying, limping or
## crawling: nothing (physics and the pose, as before). Deaths stay the ragdoll's.

const DIR := "library/"
## The clips by move (assets/animations/library/<move>.json).
const MOVES: Array[StringName] = [&"walk_gun", &"run_gun", &"idle", &"walk", &"run", &"walk_back", &"strafe_l",
		&"strafe_r", &"crouch_walk", &"crouch_idle", &"pistol_aim", &"hit_front", &"hit_head"]
## A move with no clip (none yet: the aim, the reload and the hits are to come, #539) leaves him on
## his pose. In the library but not picked by any state (the tools show them: the lineup, the sheet).
const SHOWN: Array[StringName] = [&"reload", &"stagger"]
## Faster than this (m/s) over the ground, the run.
const RUN_FROM := 2.4
## Slower than this he's standing.
const MOVE_FROM := 0.3
## Sidestepping when his feet go more across than along (the sideways share of his travel).
const SIDE_FROM := 0.7
## s to cross from one clip to the next, and to come on or let go of the layer.
const XFADE_S := 0.2
const EASE_S := 0.2
## The rig the clips' strides were measured on (thigh + shin, experiments/mocap_walk/rig_rest.json).
const RIG_LEG_M := 0.8
## The hit reactions, off (Sean: bullet hits carry no flinch, "just get rid of these winces"; the
## walks and stances don't depend on them). The lineup and tests turn them on to look.
static var hits := false

const ALL := [&"pelvis", &"abdomen", &"chest", &"neck", &"head", &"thigh_l", &"shin_l", &"foot_l",
		&"thigh_r", &"shin_r", &"foot_r", &"upper_arm_l", &"forearm_l", &"hand_l", &"upper_arm_r",
		&"forearm_r", &"hand_r"]
const LEGS := [&"thigh_l", &"shin_l", &"foot_l", &"thigh_r", &"shin_r", &"foot_r"]
const FREE_ARM := [&"upper_arm_l", &"forearm_l", &"hand_l"]
const GUN_ARM := [&"upper_arm_r", &"forearm_r", &"hand_r"]
## Poses whose legs and hips the clip may have while he walks; the pose keeps the rest of him.
const LEGS_ONLY := [&"hands_up", &"hands_bound", &"clutch", &"wince", &"shove"]
## Poses the clip has all of him in (others it never touches: what any other pose does with him is
## the point of it, a sit, a duck, the post at a pillar (#531), whatever pose comes next).
const FULL := [&"stand", &"wary", &""]

static var _clips := {}  ## move -> MotionClip (null: no file)
static var _loaded := false
## Other people's walks and runs (the manifest's `variant_of`): the base move -> the clips a man's
## seed picks from (the base's own first); a `style` variant (a drunk's walk) only for a man named
## to it in config/walks.json's `library`.
static var _pool := {}
## Each gait's and idle's mean turn a joint (clip -> {segment: Quaternion}), for his arm swing.
static var _means := {}
## The joints his arm swing scales: the arms, and the clavicles that ride with them (a clip's
## `clavicle_r`/`clavicle_l` channels, #715: a man who swings his arms more moves his shoulders more).
const ARMS := [&"upper_arm_l", &"forearm_l", &"upper_arm_r", &"forearm_r", &"clavicle_l", &"clavicle_r"]
## A side's clavicle channel goes with its upper arm: in the frame when the mask has that arm.
const CLAVICLE_ARM := {&"clavicle_r": &"upper_arm_r", &"clavicle_l": &"upper_arm_l"}
## A man's own: how much longer his stride than the clip's (his cadence), how much more his arms
## swing (both about 1, set by his seed: `choose`).
const STRIDE_SPREAD := 0.06
const ARM_SPREAD := 0.2

var move := &""  ## the clip he's on now
var w := 0.0  ## how far the layer has him (0..1)
var hips := -1.0  ## his hip joints' height in the clip, in leg lengths (-1: none)
var _phase := 0.0  ## a gait's place in its loop (0..1), by the ground he covers
var _t := 0.0  ## an idle's or a held clip's time (s)
var _from := {}  ## the last frame of the clip he's crossing from
var _xf := 1.0  ## how far across (0..1)
var _last := {}  ## his last frame out (for letting go)
## For the tools only (tools/library_lineup.gd): this move whatever his state, at this time (s;
## -1: as it plays).
var force := &""
var force_at := -1.0
var own := {}  ## base move -> his own variant (walk -> walk_e)
var stride_k := 1.0
var arm_k := 1.0
var _hit: MotionClip
var _hit_t := 0.0
## How much of each clavicle channel in his last frame is the clip's (0..1; clavicle -> share): a
## crossing to or from a clip without channels fades the clip's in or out over the crossing (the
## other end is the deform rig's drive from his arms, which no frame holds). HumanBody._pose_deform
## takes it with the layer's weight.
var clav_k := {}
## `plan`'s for `frame`: the clip's time, the joints it has of him; whether it crossed to a new clip
## this tick (`_from` taken from `_last`).
var _at := 0.0
var _mask: Array = []
var switched := false


## The clips, once, on the main thread (MotionClip's cache isn't for workers).
static func preload_clips() -> void:
	if _loaded:
		return
	_loaded = true
	for m: StringName in MOVES + SHOWN:
		_clips[m] = MotionClip.load_clip(StringName(DIR + String(m)))
	var path := "res://assets/animations/library/manifest.json"
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var clips: Dictionary = (man as Dictionary).get("clips", {}) if man is Dictionary else {}
	for k: String in clips:
		var e: Dictionary = clips[k]
		if not e.has("variant_of"):
			continue
		var c := MotionClip.load_clip(StringName(DIR + k))
		if c == null:
			continue
		_clips[StringName(k)] = c
		var base := StringName(e.variant_of)
		if not e.get("style", false):
			if not _pool.has(base):
				_pool[base] = [base] if _clips.get(base) != null else []
			(_pool[base] as Array).append(StringName(k))
	for k: StringName in _clips:
		var c := _clips[k] as MotionClip
		if c != null and c.kind in [&"gait", &"idle"]:
			_means[k] = _mean_turns(c)
	for k: StringName in _clips:
		_native_add(k, _clips[k])
	# Only a live recovery samples these additive turns. Skip gait registration.
	var step := MotionClip.load_clip(&"back_step")
	if step != null and not step.frames.is_empty():
		_clips[&"back_step"] = step
	var recoil := MotionClip.load_clip(&"brace_recoil")
	if recoil != null and not recoil.frames.is_empty():
		_clips[&"brace_recoil"] = recoil


## Each arm joint's mean turn over the clip (a normalised sum, the signs lined up with the first).
static func _mean_turns(c: MotionClip) -> Dictionary:
	var out := {}
	for sid: StringName in ARMS:
		var sum := Vector4.ZERO
		var first := Quaternion.IDENTITY
		var have := false
		for fr: Dictionary in c.frames:
			if not fr.has(sid):
				continue
			var q: Quaternion = fr[sid]
			if not have:
				first = q
				have = true
			if q.dot(first) < 0.0:
				q = -q
			sum += Vector4(q.x, q.y, q.z, q.w)
		if have and sum.length() > 1e-6:
			sum = sum.normalized()
			out[sid] = Quaternion(sum.x, sum.y, sum.z, sum.w)
	return out


## His own walk and run, stride and arm swing (on the main thread, as he's made): a walk named for
## him or his model in config/walks.json's `library`, else one of the pool by his seed; his stride
## and swing a little either side of the clip's, by his seed too.
func choose(body: HumanBody) -> void:
	var h: int = hash(String(body.person_id)) ^ (body.rng_seed * 7919)
	var named := WalkStyles.library_for(body.person_id, body.body_model)
	for base: StringName in _pool:
		var pool: Array = _pool[base]
		if pool.is_empty():
			continue
		own[base] = pool[posmod(h, pool.size())]
	if named != &"" and _clips.get(named) != null:
		var base := StringName(String(named).split("_")[0])
		own[base] = named
	var r := RandomNumberGenerator.new()
	r.seed = h
	stride_k = 1.0 + r.randf_range(-STRIDE_SPREAD, STRIDE_SPREAD)
	arm_k = 1.0 + r.randf_range(-ARM_SPREAD, ARM_SPREAD)


## Step 15 (#1714): each move's clip registered with HumanBody.pose_core as it loads (move -> its
## index there), so the native can build his frame; and the joints' bits of a mask (ALL's order).
static var _native := {}
const _ALL_BITS := 0x1ffff


static func _native_add(m: StringName, c: MotionClip) -> void:
	var pc: Object = HumanBody.pose_core
	if pc == null or c == null or c.frames.is_empty() or _native.has(m):
		return
	var chans: Array = ALL + [&"clavicle_r", &"clavicle_l"]
	var f := PackedFloat32Array()
	var h := PackedByteArray()
	for fr: Dictionary in c.frames:
		for sid: StringName in chans:
			var q: Quaternion = fr.get(sid, Quaternion.IDENTITY)
			f.append_array([q.x, q.y, q.z, q.w])
			h.append(1 if fr.has(sid) else 0)
	var mean: Dictionary = _means.get(m, {})
	var mf := PackedFloat32Array()
	var mh := PackedByteArray()
	for sid: StringName in chans:
		var q: Quaternion = mean.get(sid, Quaternion.IDENTITY)
		mf.append_array([q.x, q.y, q.z, q.w])
		mh.append(1 if mean.has(sid) else 0)
	var i: int = pc.add_clip(c.fps, f, h, mf, mh)
	if i >= 0:
		_native[m] = i


## `mask_for` as bits (ALL's order), for the native.
static func mask_bits(mask: Array) -> int:
	if mask.is_empty():
		return 0
	if mask == ALL:
		return _ALL_BITS
	var b := 0
	for sid: StringName in mask:
		var k := ALL.find(sid)
		if k >= 0:
			b |= 1 << k
	return b


static func clip(m: StringName) -> MotionClip:
	return _clips.get(m) as MotionClip


## Which of his joints the clip leads in `pose` (empty: none), armed or not.
static func mask_for(pose: StringName, armed: bool, moving: bool) -> Array:
	if pose == &"aim" or pose == &"crouch_aim":
		return LEGS + FREE_ARM
	if pose == &"crouch":
		return ALL.filter(func(s: StringName) -> bool: return not (armed and s in GUN_ARM))
	if pose in LEGS_ONLY:
		return ([&"pelvis"] + LEGS) if moving else []
	return ALL if pose in FULL else []


## The move for his state: `pose`, how fast and which way his feet take him (`local`: his travel
## this tick in his own frame, x his right, -z ahead, m/s).
static func move_for(pose: StringName, gait: StringName, speed: float, local: Vector3) -> StringName:
	var crouched := pose == &"crouch" or pose == &"crouch_aim"
	var moving := speed >= MOVE_FROM and (gait == &"walk" or gait == &"run")
	if crouched:
		return &"crouch_walk" if moving else &"crouch_idle"
	if moving:
		var flat := Vector2(local.x, local.z)
		if flat.length() > 0.05:
			var across := absf(flat.x) / flat.length()
			if across > SIDE_FROM:
				return &"strafe_r" if flat.x > 0.0 else &"strafe_l"
			if flat.y > 0.0:
				return &"walk_back"
		return &"run" if speed > RUN_FROM else &"walk"
	if pose == &"aim":
		return &"pistol_aim"
	return &"idle"


## This tick's frame (segment -> Quaternion) for the joints the clip has of him, or {} when it has
## none (and the layer's eased off). `body`: a HumanBody, its own fields only.
func now(body: HumanBody, delta: float) -> Dictionary:
	return frame(plan(body, delta))


## `now`'s choices (step 15, #1714): which clip, where in it (`at`), which of him (`mask`), the
## layer's weight and crossing; the clip, or null when he's on none (the layer easing off). `frame`
## builds the frame from them in script, PoseCore natively (`HumanBody._pose_native_job`).
func plan(body: HumanBody, delta: float) -> MotionClip:
	switched = false
	# Preserve the idle stance under a brace or recovery step. The boots plant in world space.
	var bracing := body.stumbling > 0.0 and (body._stumble.has("catch") or body._stumble.has("step"))
	var off: bool = body.limp or body.prone or body.rising or (body.stumbling > 0.0 and not bracing) or body.dragged_by != null \
			or body.gait == &"limp" or body.gait == &"crawl"
	var armed: bool = body.held_gun != null and not body.gun_holstered
	var moving: bool = body.move_speed >= MOVE_FROM and (body.gait == &"walk" or body.gait == &"run")
	var mask := [] if off else mask_for(body.pose, armed, moving)
	var want := &"" if mask.is_empty() else move_for(body.pose, body.gait, body.move_speed, body.lib_travel)
	if force != &"" and not mask.is_empty():
		want = force
	elif armed and (want == &"walk" or want == &"run") and clip(StringName(String(want) + "_gun")) != null:
		# A gun in his hand: Uthana's walk and run holding it (#539), not his own empty-handed one.
		want = StringName(String(want) + "_gun")
	elif own.has(want):
		want = own[want]
	var c := clip(want) if want != &"" else null
	if c == null or c.frames.is_empty():
		w = move_toward(w, 0.0, delta / EASE_S)
		hips = -1.0
		move = &""
		return null
	if want != move:
		if move != &"":
			_from = _last.duplicate()
			switched = true
			_xf = 0.0
		if c.kind != &"gait":
			_t = 0.0
		move = want
	w = move_toward(w, 1.0, delta / EASE_S)
	_xf = move_toward(_xf, 1.0, delta / XFADE_S)
	var at := 0.0
	var length := c.length()
	if c.kind == &"gait" and c.stride > 0.0:
		var stride := c.stride * stride_k * body.leg_length() / RIG_LEG_M
		_phase = fposmod(_phase + delta * body.move_speed / maxf(stride, 0.1), 1.0)
		at = _phase * length
	else:
		if not bracing:
			_t += delta
		at = fposmod(_t, length) if c.loop and length > 0.0 else minf(_t, length)
	if force_at >= 0.0:
		at = minf(force_at, length)
	hips = c.hips_at(at)
	_at = at
	_mask = mask
	return c


## The frame `plan` chose, in script: the clip's sample for his mask, his arm swing, the crossing,
## the clavicles (`_last` and `clav_k` after); `_last` (or {}) while the layer eases off.
func frame(c: MotionClip) -> Dictionary:
	if c == null:
		return _last if w > 0.0 else {}
	var mask := _mask
	var f := c.sample(_at)
	var out := {}
	var means: Dictionary = _means.get(move, {}) if absf(arm_k - 1.0) > 0.01 else {}
	for sid: StringName in mask:
		if not f.has(sid):
			continue
		var q: Quaternion = f[sid]
		if means.has(sid):
			# His arm swing: the clip's turn about its mean, more or less.
			var mean: Quaternion = means[sid]
			var d := (mean.inverse() * q).normalized()
			var ang := d.get_angle()
			if ang > 1e-4:
				q = (mean * Quaternion(d.get_axis().normalized(), ang * arm_k)).normalized()
		if _xf < 1.0 and _from.has(sid):
			q = (_from[sid] as Quaternion).slerp(q, smoothstep(0.0, 1.0, _xf))
		out[sid] = q
	# The clavicles (#715): a side's channel when the mask has its upper arm, scaled about the
	# clip's mean with his arm swing; crossing to or from a clip without one, its share fades.
	var s := smoothstep(0.0, 1.0, _xf) if _xf < 1.0 else 1.0
	var k := {}
	for cid: StringName in CLAVICLE_ARM:
		var has_new: bool = f.has(cid) and (CLAVICLE_ARM[cid] in mask)
		var has_old: bool = s < 1.0 and _from.has(cid)
		if not has_new and not has_old:
			continue
		var q := Quaternion.IDENTITY
		if has_new:
			q = f[cid]
			if means.has(cid):
				var mean: Quaternion = means[cid]
				var d := (mean.inverse() * q).normalized()
				var ang := d.get_angle()
				if ang > 1e-4:
					q = (mean * Quaternion(d.get_axis().normalized(), ang * arm_k)).normalized()
		if has_new and has_old:
			q = (_from[cid] as Quaternion).slerp(q, s)
			k[cid] = 1.0
		elif has_new:
			k[cid] = s
		else:
			q = _from[cid]
			k[cid] = 1.0 - s
		out[cid] = q
	clav_k = k
	_last = out
	return out


## Down (the ragdoll has him): the layer lets go at once, as a played clip does.
func let_go() -> void:
	w = 0.0
	move = &""
	hips = -1.0
	_last = {}
	_hit = null


## A small reaction to a hit he stays up from, on top of whatever has him (each joint turned by
## what the clip turns from its first frame): from the front only, the head's for a head or neck
## hit, else the chest's. The libraries have no hits from behind or the side.
func on_hit(body: HumanBody, info: Dictionary) -> void:
	if not hits or body.limp or body.prone:
		return
	var dir: Vector3 = info.get("direction", Vector3.ZERO)
	var ahead := -body.global_basis.z
	if Vector2(dir.x, dir.z).length() < 0.1 or Vector2(dir.x, dir.z).normalized().dot(Vector2(ahead.x, ahead.z).normalized()) > -0.3:
		return  # not from in front of him
	var seg: StringName = info.get("segment", &"")
	_hit = clip(&"hit_head" if seg == &"head" or seg == &"neck" else &"hit_front")
	_hit_t = 0.0


## The hit's turns this tick (segment -> Quaternion, each a turn on top of his joint), {} when none.
## His gun arm is left alone.
func hit_now(delta: float) -> Dictionary:
	if _hit == null:
		return {}
	_hit_t += delta
	var length := _hit.length()
	if _hit_t >= length or _hit.frames.is_empty():
		_hit = null
		return {}
	var k := minf(1.0, minf(_hit_t, length - _hit_t) / 0.06)
	var f0: Dictionary = _hit.frames[0]
	var f := _hit.sample(_hit_t)
	var out := {}
	for sid: StringName in f:
		if sid in GUN_ARM or sid in LEGS or sid == &"pelvis" or not f0.has(sid):
			continue
		var d: Quaternion = (f0[sid] as Quaternion).inverse() * (f[sid] as Quaternion)
		out[sid] = Quaternion.IDENTITY.slerp(d, k)
	return out
