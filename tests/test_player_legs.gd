extends TestCase
## Your legs are the painted man's own (#1882, PlayerLegs; Sean, 2026-12-13: the kick's grey capsule):
## his trousers and boots, cut from his model and skinned to the body's hip and knee pivots.

var body: PlayerBody


func before_each() -> void:
	body = PlayerBody.new()
	add_child(body)


func after_each() -> void:
	body.queue_free()


func test_the_legs_are_his_and_stand_where_yours_do() -> void:
	if not PeopleBodies.has_model(HeldHand.MODEL):
		return
	check_eq(body.legs.size(), 2, "both legs made from his model")
	if body.legs.size() < 2:
		return
	for i in 2:
		var l := body.legs[i]
		var mi := l.find_child("Leg", true, false) as MeshInstance3D
		check(mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0, "leg %d has a mesh" % i)
		l.pose()
		var foot := l.boot()
		print("  leg %d: hips at %s, boot at %s (body space %s)" % [i, l.position, foot, body._hips.transform * foot])
		var b := body._hips.transform * foot
		check(absf(b.y) < 0.2, "standing, the boot's on the ground (%.2f m)" % b.y)
		check(signf(b.x) == (-1.0 if i == 0 else 1.0), "leg %d on its own side (x %.2f)" % [i, b.x])
		# Its vertices in leg space sit under the hip, not off somewhere.
		var aabb := mi.mesh.get_aabb()
		print("  leg %d mesh aabb %s" % [i, aabb])
		check(aabb.position.y < -0.6 and aabb.end.y > -0.2 and aabb.size.x < 0.5, "leg %d's mesh hangs from its hip (%s)" % [i, aabb])


func test_a_kick_brings_the_boot_up_and_out_in_front() -> void:
	if body.legs.size() < 2:
		return
	var l := body.legs[1]
	l.pose()
	var stand := body._hips.transform * l.boot()
	body.kick_leg(Vector2(1.0, 1.0))
	l.pose()
	var out := body._hips.transform * l.boot()
	print("  boot standing %s, kicked %s" % [stand, out])
	check(out.y > stand.y + 0.6, "the boot comes up toward the hip (%.2f m)" % (out.y - stand.y))
	check(out.z < stand.z - 0.6, "and out in front (%.2f m)" % (stand.z - out.z))
