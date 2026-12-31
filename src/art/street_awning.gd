class_name StreetAwning
extends Node3D
## A canvas awning on a front (#2305, art's StreetFront builds it): striped cloth laced along a walk's
## beam, out over iron arms to a front bar, a scalloped valance under it. Drawn, nothing to hit yet: a
## fitting, hung on its beam alone (Fittings drops it when the beam goes). Its cloth as a thing that
## tears, burns and takes a ball is the awnings' second step (#2305, PR 2).

## The member it hangs on.
var beam: StringName

## The front it hangs on, whose awnings cast as one (StreetFront.shade); null once it is down.
var front: Node3D


## Come down (Fittings puts it in a falling body): it casts its own shadow again, and the ones still up
## cast without it.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PARENTED or front == null or get_parent() == front or is_queued_for_deletion():
		return
	var cloth := get_node_or_null(^"Canvas") as MeshInstance3D
	if cloth:
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var was := front
	front = null
	if is_instance_valid(was):
		StreetFront.shade(was)
