extends TestCase
## One revolver ball into a boardwalk (#1459): it holes a plank or a post and the walk stands. The
## playtest of saloon B saw one ball bring down 45-70 members of a valley walk three times in eight
## fights: the walks didn't stand as built by their own analysis (an awning's posts on the planks
## and its ledger on nothing, joists joined between posts, posts on rising ground not on it, a post's
## two edges taken as two supports for tipping), and the ball's hole was only the first thing to set
## an analysis going. A walk as the valley builds one: on posts over ground that rises under it, a
## rail, an awning, a flight to the street.

var world: Node3D
var ballistics: Ballistics
var walk: Boardwalk
var broke: Array[StringName] = []


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	walk = Boardwalk.new()
	walk.structure_id = &"shotwalk"
	walk.length = 16.4
	walk.walk_depth = 2.4
	walk.top = 0.95
	walk.on_posts = true
	walk.rail = true
	walk.awning = 2.8
	walk.steps = [Vector2(8.0, 1.5)]
	walk.max_riser = true
	# The ground under it rises 0.25 m along it and 0.1 m toward the building (the side walk's).
	walk.ground_at = func(x: float, z: float) -> float: return x * 0.015 - (z + 2.4) * 0.04
	world.add_child(walk)
	broke.clear()
	Events.member_broken.connect(_on_broken)
	await physics_frames(2)


func after_each() -> void:
	Events.member_broken.disconnect(_on_broken)
	world.queue_free()
	await physics_frames(1)


func _on_broken(id: StringName) -> void:
	broke.append(id)


func _fire_at(m: StructureMember, from_offset: Vector3) -> Ballistics.Bullet:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var aim := m.global_position
	var from := aim + from_offset
	return ballistics.fire(from, (aim - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)


func _first(prefix: String, upright := false) -> StructureMember:
	for m in walk.get_members():
		if String(m.member_id).begins_with("shotwalk/" + prefix) and (not upright or m.is_upright()):
			return m
	return null


func test_a_walk_on_posts_with_an_awning_stands_as_built() -> void:
	var a := StructuralAnalysis.new().analyse(walk)
	check(a.overloaded().is_empty(), "nothing overloaded as built: %s" % [a.overloaded().slice(0, 4)])
	check(a.falling.is_empty(), "nothing without a load path: %s" % [a.falling.slice(0, 4)])
	check_eq(walk.settle().size(), 0, "settled untouched, nothing comes down")
	var ledger := _first("awning/ledger")
	check(ledger != null and ledger.grounded, "the awning's ledger is held by the building it's nailed to")
	for m in walk.get_members():
		if m.kind == &"post":
			check(m.grounded, "%s stands on the ground" % m.member_id)
	# Every joist butts to the next over a post: each bears on two at least.
	for m in walk.get_members():
		if String(m.member_id).contains("/joist/"):
			var posts := m.supported_by.filter(func(id: StringName) -> bool: return String(id).contains("/post/"))
			check(posts.size() >= 2, "%s on two posts or more (%d)" % [m.member_id, posts.size()])


func test_a_ball_through_a_post_holes_it_and_the_walk_stands() -> void:
	var post := _first("post/0_3")
	check(post != null, "a street-side post under the walk")
	var b := _fire_at(post, Vector3(0.3, 0.2, -6.0))
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(60)
	check(post.holes.size() >= 1, "the post's holed")
	check(not post.broken, "a .45 ball doesn't cut a 12 cm post (section left %.2f)" % post.section_left(walk.tuning))
	check(broke.is_empty(), "nothing else came down: %s" % [broke.slice(0, 6)])


func test_a_ball_through_an_awning_post_and_a_plank_leaves_the_walk_up() -> void:
	var apost := _first("awning/post2")
	var b := _fire_at(apost, Vector3(0.5, 0.0, -6.0))
	await wait_until(func() -> bool: return not b.alive, 60)
	var plank := _first("plank/020")
	var b2 := _fire_at(plank, Vector3(1.0, 2.5, -4.0))
	await wait_until(func() -> bool: return not b2.alive, 60)
	await physics_frames(60)
	check(apost.holes.size() >= 1 and not apost.broken, "the awning post holed, standing")
	check(plank.holes.size() >= 1, "the plank holed")
	check(broke.size() <= 1, "at most the plank itself gave (%d: %s)" % [broke.size(), broke.slice(0, 6)])
