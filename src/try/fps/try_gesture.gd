class_name TryGesture
## ChatGPT's first-person layer (First Person 16's first sweep, the playable project `chatgpt/fps-1`
## in the private Studio; made by ChatGPT, ported here for #2091 behind `try fps`): after the hammer is
## thumbed back the thumb comes off it and settles along a recorded path instead of snapping home; the
## forearms trail the wrist a little through the reload; the left sleeve's leading edge is eased in
## from below as the support hand enters. A layer over the game's own poses: `restore()` puts every
## node back before the game poses the next frame; the state machine keeps the timing, and a reload
## or a holster cuts the thumb's path short. ChatGPT's numbers are kept.
extends RefCounted

var clock := -1.0
var saved := {}
var last := Vector3.ZERO
var smooth := Vector3.ZERO
var motion_weight := 0.0


func start() -> void:
	clock = 0.0


func restore() -> void:
	for node in saved:
		if is_instance_valid(node):
			node.transform = saved[node]
	saved.clear()


func sample(i: int, j: int) -> Quaternion:
	var v: Array = SWEEP[mini(i, SWEEP.size() - 1)][j]
	return Quaternion(v[0], v[1], v[2], v[3]).normalized()


## `g` the Colt's view (RevolverViewmodel), `reload` its TryReload (which keeps the elbows' own drop).
func blend(g: RevolverViewmodel, reload: TryReload, delta: float) -> void:
	var h: HeldHand = g.hand.held
	if h == null or g.left_hand == null:
		return
	# Ease the cloth's leading edge below the frame as the support hand enters.
	if g._load_k > 0.01 and g._load_k < 0.4:
		var pivot: Node3D = g._left_pivot
		if not reload._saved.has(pivot):
			saved[pivot] = pivot.transform
		var k: float = 1.0 - smoothstep(0.27, 0.40, g._load_k)
		var v: Vector3 = g.basis * pivot.position
		var correction: float = lerpf(1.0, g.view_scale(), k)
		v.x *= correction
		v.y *= correction
		pivot.position = g.basis.inverse() * v
	# The reload's follow-through, driven by the hand-over, not a film clock.
	var w: Vector3 = (g.get_parent() as Node3D).to_local(h.wrist.global_position)
	if last != Vector3.ZERO and delta > 0.0:
		var v: Vector3 = ((w - last) / maxf(delta, 0.004)).limit_length(1.2)
		smooth = smooth.lerp(v, 1.0 - exp(-delta * 14.0))
	last = w
	motion_weight = move_toward(motion_weight, clampf(g._load_k * 2.0, 0.0, 1.0), delta * 6.0)
	for arm: HeldHand in [h, g.left_hand]:
		if not reload._elbows.has(arm):
			reload._elbows[arm] = arm.elbow_drop
		arm.elbow_drop -= smooth * (motion_weight * (0.033 if arm == h else 0.015))
	if clock < 0.0:
		return
	clock += delta
	var reach: float = g.tuning.cock_time
	var u: float = clock / reach
	var t: float = lerpf(0.0, 11.0, clampf(u, 0.0, 1.0)) if u < 1.0 else 11.0 + (clock - reach) * 17.0 / 0.27
	var thumb: Array = h.fingers.get("thumb", [])
	if t >= 28.0 or g._load_k > 0.01 or not g.drawn or thumb.size() < 3:
		clock = -1.0
		return
	var weight := smoothstep(0.0, 3.0, t) * (1.0 - smoothstep(23.0, 28.0, t))
	var inv: Transform3D = h.global_transform.affine_inverse()
	for j in 3:
		var node: Node3D = thumb[j]
		saved[node] = node.transform
		var pose := sample(int(t), j).slerp(sample(int(t) + 1, j), fmod(t, 1.0))
		var rest: Basis = (inv * (node.get_parent() as Node3D).global_transform).basis.orthonormalized()
		node.quaternion = node.quaternion.slerp(rest.get_rotation_quaternion().inverse() * pose, weight)
	h._pose()


## The thumb's three joints, a quaternion each in the hand's space, 29 frames (First Person 16).
const SWEEP := [
	[[0.8768119, 0.3218289, 0.2187041, 0.2824814], [0.7151154, 0.4803074, 0.1484398, 0.4856752], [0.5942068, 0.6237015, 0.0398018, 0.506291]],
	[[0.8768008, 0.3218608, 0.2187135, 0.2824721], [0.7173077, 0.478756, 0.1497318, 0.4835728], [0.5976017, 0.6218676, 0.0421998, 0.5043532]],
	[[0.8767992, 0.3220237, 0.2188543, 0.2821822], [0.7323931, 0.4677542, 0.1588266, 0.468594], [0.6212428, 0.6084127, 0.0593243, 0.4902775]],
	[[0.893926, 0.3044115, 0.209423, 0.2537162], [0.7544076, 0.4594345, 0.1652637, 0.4387224], [0.6524339, 0.5923949, 0.0844973, 0.465036]],
	[[0.9415049, 0.240002, 0.1677961, 0.1667696], [0.82379, 0.4158252, 0.155635, 0.3524729], [0.7351038, 0.5384077, 0.1199673, 0.3941413]],
	[[0.9782677, 0.1681796, 0.1122472, 0.0459175], [0.8962856, 0.3561632, 0.1249212, 0.2328407], [0.8283761, 0.4612987, 0.1324377, 0.2888888]],
	[[0.9894184, 0.1179932, 0.0813733, -0.0225201], [0.9540874, 0.26039, 0.0878642, 0.1191392], [0.9149274, 0.3415889, 0.112254, 0.1833682]],
	[[0.9904482, 0.0974865, 0.0933214, 0.0282813], [0.986266, 0.1435593, 0.0426137, 0.0696719], [0.9700679, 0.2138616, 0.0392657, 0.1081187]],
	[[0.9847384, 0.0952802, 0.0959789, 0.1095444], [0.9936556, 0.0674832, -0.0132151, 0.0889947], [0.9840429, 0.1494525, -0.0261598, 0.0929469]],
	[[0.9809121, 0.0929265, 0.0800015, 0.1509167], [0.9897422, 0.048571, -0.0510201, 0.1242913], [0.9809606, 0.1462065, -0.0445959, 0.1197963]],
	[[0.982386, 0.0850782, 0.0760745, 0.14796], [0.9898737, 0.0652381, -0.0341887, 0.1213475], [0.9792876, 0.1528429, -0.0199572, 0.131288]],
	[[0.9861494, 0.0700601, 0.0754458, 0.1300337], [0.9836265, 0.0855785, 0.0174831, 0.1576374], [0.9647539, 0.1586036, 0.0361512, 0.2068529]],
	[[0.9888288, 0.0648366, 0.0820605, 0.106208], [0.9694918, 0.1212146, 0.0728213, 0.2002241], [0.9314139, 0.1931745, 0.1025469, 0.2909226]],
	[[0.9898468, 0.0714259, 0.0928051, 0.0805531], [0.9566714, 0.1607482, 0.1135738, 0.2145712], [0.8992198, 0.2370262, 0.158756, 0.3316908]],
	[[0.9895958, 0.0720204, 0.0958026, 0.0795953], [0.9503429, 0.1738712, 0.1294395, 0.2232999], [0.8869793, 0.2459328, 0.1737455, 0.3501392]],
	[[0.9898318, 0.0732467, 0.0957988, 0.0754355], [0.9507554, 0.1788983, 0.1296218, 0.2173886], [0.8916261, 0.2527703, 0.1680986, 0.335936]],
	[[0.9859051, 0.1072772, 0.1258434, 0.0254261], [0.9405872, 0.2310407, 0.1674292, 0.1840748], [0.8701408, 0.3278783, 0.2194894, 0.2952545]],
	[[0.9733229, 0.1501005, 0.1732485, -0.0098793], [0.9191424, 0.2903536, 0.2072033, 0.1671495], [0.8186759, 0.4214205, 0.287528, 0.2636333]],
	[[0.9538196, 0.1977921, 0.2226042, -0.0394191], [0.8894323, 0.3500265, 0.2462717, 0.1604426], [0.7516319, 0.4859655, 0.3587362, 0.2649442]],
	[[0.9332082, 0.2604846, 0.2437374, -0.0431547], [0.8637581, 0.3975332, 0.2504889, 0.1820573], [0.7073196, 0.5108851, 0.3879387, 0.2969832]],
	[[0.9150256, 0.3220627, 0.242905, 0.001075], [0.8464126, 0.4191776, 0.2258953, 0.238427], [0.7027056, 0.5097432, 0.3582632, 0.3435321]],
	[[0.9001396, 0.349986, 0.2454573, 0.0837218], [0.8288786, 0.4225566, 0.2113868, 0.2995358], [0.7147299, 0.5146939, 0.2867264, 0.376881]],
	[[0.8930926, 0.3450868, 0.2231773, 0.1830101], [0.8085632, 0.4391338, 0.1899523, 0.3424985], [0.7230857, 0.5395858, 0.1709744, 0.3959319]],
	[[0.880513, 0.3298914, 0.2163666, 0.2627815], [0.7982549, 0.4286676, 0.1940503, 0.3760023], [0.7194737, 0.5502068, 0.1277139, 0.4041279]],
	[[0.8742585, 0.3298392, 0.2204612, 0.2797768], [0.7867018, 0.43003, 0.1971709, 0.3966085], [0.6996269, 0.5621585, 0.1254951, 0.4227897]],
	[[0.8737398, 0.3301885, 0.2213102, 0.2803146], [0.7689441, 0.4441045, 0.1879257, 0.4197382], [0.674498, 0.5792033, 0.1079988, 0.4448735]],
	[[0.8747242, 0.3274618, 0.2205147, 0.2810684], [0.7521086, 0.4559937, 0.1755815, 0.4422368], [0.6496713, 0.594275, 0.0865093, 0.4661336]],
	[[0.8759112, 0.3242721, 0.2194906, 0.2818705], [0.7365121, 0.4662118, 0.163326, 0.4620835], [0.6263185, 0.6070532, 0.065585, 0.4846755]],
	[[0.876592, 0.3224271, 0.2188967, 0.2823321], [0.723788, 0.4745256, 0.1540778, 0.4766723], [0.6072028, 0.6170321, 0.0496663, 0.4981059]],
]
