extends TestCase
## Furnishings inside a building you're well away from cast no sun shadow (#2220, `RoomShadows`): its walls and its
## porch always do, and back near they all cast again.

const SpecBuilding := preload("res://src/structures/spec_building.gd")

var world: Node3D
var b: FalseFrontBuilding
var rooms: RoomShadows


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	b = SpecBuilding.new()
	b.set(&"spec_path", "res://config/buildings/railroad_saloon.json")
	b.structure_id = &"rooms_test"
	world.add_child(b)
	rooms = RoomShadows.new()
	world.add_child(rooms)
	rooms.add(b)
	await physics_frames(KitProp.SETTLE_FRAMES + 4)
	await process_frames(2)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func test_held_well_away_and_let_go_near() -> void:
	var front := b.to_global(Vector3(b.width * 0.5, 1.7, 0.0))
	var out := -b.global_basis.z
	rooms.look(b, front + out * 20.0)
	check(not rooms.is_held(b), "near: they cast")
	rooms.look(b, front + out * (RoomShadows.REACH + 2.0))
	check(not rooms.is_held(b), "a step past the reach: no change yet (no flicker on the line)")
	rooms.look(b, front + out * (RoomShadows.REACH + RoomShadows.SLACK + 1.0))
	check(rooms.is_held(b), "well away: held")
	rooms.look(b, front + out * (RoomShadows.REACH + 2.0))
	check(rooms.is_held(b), "a step back: still held")
	rooms.look(b, front + out * (RoomShadows.REACH - 1.0))
	check(not rooms.is_held(b), "near again: they cast")
	rooms.look(b, b.to_global(Vector3(b.width * 0.5, 5.0, b.depth * 0.5)))
	check(not rooms.is_held(b), "inside: they cast")


func test_only_what_stands_in_its_rooms() -> void:
	var list := rooms._inside(b)
	check(list.size() > 10, "its furnishings (%d)" % list.size())
	var batch := PropBatch.for_prop(b)
	var inv := b.global_transform.affine_inverse()
	for g: GeometryInstance3D in list:
		if batch and batch.is_ancestor_of(g):
			continue
		check((b.get(&"_furnish") as Node).is_ancestor_of(g), "%s is a furnishing, not the building's own" % g.name)
		var at := inv * (g.global_transform * g.get_aabb()).get_center()
		check(at.x > 0.0 and at.x < b.width and at.z > 0.0 and at.z < b.depth, "%s stands inside" % g.name)
	check(batch != null and not batch.cells_in(b).is_empty(), "its props drawn together with them")


func test_freed_while_held_is_let_go_of() -> void:
	rooms.look(b, b.to_global(Vector3(0, 0, -80.0)))
	check(rooms.is_held(b), "held")
	for g: GeometryInstance3D in rooms._held[b].slice(0, 5):
		g.queue_free()
	await process_frames(2)
	rooms.look(b, b.to_global(Vector3(0, 0, -5.0)))
	check(not rooms.is_held(b), "let go, the freed ones passed over")
