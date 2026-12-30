class_name StreetAwning
extends Node3D
## A canvas awning on a front (#2305, art's StreetFront builds it): striped cloth laced along a walk's
## beam, out over iron arms to a front bar, a scalloped valance under it. Drawn, nothing to hit yet: a
## fitting, hung on its beam alone (Fittings drops it when the beam goes). Its cloth as a thing that
## tears, burns and takes a ball is the awnings' second step (#2305, PR 2).

## The member it hangs on.
var beam: StringName
