class_name HitchingRail
extends Structure
## Two posts and a rail. Runs along +X from the origin. The rail cracks under a kick (#1921: WoodFracture).
##
## **Pulled at** (#2154, `pull`): a horse hauling back on his reins loads each post by the lever, the nearer one the
## more; a post gives at the ground when that's past what it holds (`post_holds`: a cantilever's M = sigma x b^3 / 6 at
## its foot, sigma the pine's own bending strength), and it takes the rail with it, off the other post's nails. A
## rotten post (`rot`: post id -> the share of sound wood left at the ground) holds that share.

## Pine's bending strength wet and weathered (Pa): the FPL Wood Handbook's green ponderosa, ~35 MPa.
const POST_MOR := 3.5e7

@export var length := 2.4
@export var height := 1.05
## Posts rotted at the ground: member id -> the share of its strength left.
var rot := {}


func build() -> void:
	for i in 2:
		var x := 0.06 if i == 0 else length - 0.06
		add_member("post%d" % i, &"post", &"framing", Vector3(0.12, height, 0.12), Vector3(x, height * 0.5, 0.0))
	add_member("rail", &"beam", &"weathered_pine", Vector3(length + 0.1, 0.09, 0.09), Vector3(length * 0.5, height + 0.045, 0.0))
	# Its wood cracks under a kick or a man thrown on it short of breaking, and splits under a grazing
	# ball (#1921: WoodFracture.takes; the posts set in the ground too).
	set_meta(&"wood_cracks", true)


## Whether it stands to tie a horse to: both posts and the rail.
func stands() -> bool:
	for id: String in ["post0", "post1", "rail"]:
		var m := _part(id)
		if m == null or m.broken:
			return false
	return true


func _part(id: String) -> StructureMember:
	return get_member(StringName("%s/%s" % [structure_id, id]))


## The pull at the rail's height (N) that breaks a post off at the ground.
func post_holds(id: String) -> float:
	var m := _part(id)
	if m == null or m.broken:
		return 0.0
	var b := m.size.x
	return POST_MOR * b * b * b / 6.0 / height * float(rot.get(id, 1.0))


## Pulled with `newtons` at `x` along it: null if it holds, else the post gives and comes away with the rail in one
## piece (the body), its other post left standing.
func pull(x: float, newtons: float) -> RigidBody3D:
	if not stands():
		return null
	var far := clampf((x - 0.06) / maxf(length - 0.12, 0.1), 0.0, 1.0)
	var over := ""
	if newtons * (1.0 - far) > post_holds("post0"):
		over = "post0"
	elif newtons * far > post_holds("post1"):
		over = "post1"
	if over == "":
		return null
	var post := _part(over)
	var at := post.global_position
	Events.noise.emit(at, 60.0, &"timber", self)
	var n := rubble.size()
	breaks_up = false  # (the rail's bolted through that post: they stay the one piece as it's dragged)
	_drop([post.member_id, _part("rail").member_id])
	settle_soon()
	return rubble[rubble.size() - 1] if rubble.size() > n else null
