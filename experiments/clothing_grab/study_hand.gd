extends RefCounted
## Left glove study. Pad targets use persistent material points on a 4 mm test grid.
var paths: Array=[]
var min_gap:=INF
var max_gap:=-INF
var pad_offset:=0.0

static func elbow(a: Vector3,b: Vector3,pole: Vector3,l1: float,l2: float) -> Vector3:
	var axis:=(b-a).normalized()
	var d:=maxf(0.0001,a.distance_to(b))
	var u:=clampf((l1*l1+d*d-l2*l2)/(2*d),0,l1)
	return a+axis*u+pole.slide(axis).normalized()*sqrt(maxf(0,l1*l1-u*u))

func track(g, mesh) -> void:
	paths.clear()
	var k: float=g.amount
	var away:=0.0
	match g.phase:
		"idle": away=1
		"reach": away=1.0-smoothstep(0,0.8,g.age)
		"open": away=0.32*smoothstep(.09,.35,g.age)
		"recover": away=0.32+0.68*smoothstep(0,.35,g.age)
	var off:=Vector3(-.078,-.245,.118)*away
	var o: Vector3=mesh.origin+g.pull+off
	var palm:=o+Vector3(-.043,-.012,.029+.042*k)
	var wrist:=palm+Vector3(-.046,-.059,.021)
	var arm:=wrist+Vector3(-.122,-.165,.087)
	paths.append([3,[arm,wrist.lerp(arm,.45),wrist.lerp(arm,.16),wrist],[.051,.048,.041,.034],.87])
	paths.append([4,[wrist.lerp(arm,.19),wrist.lerp(arm,.175),wrist.lerp(arm,.04),wrist.lerp(arm,.025)],[.041,.044,.041,.039],.87])
	paths.append([2,[wrist.lerp(arm,.045),wrist,wrist.lerp(palm,.52),palm,palm+Vector3(.011,.013,-.004),palm+Vector3(.015,.017,-.008)],[.030,.031,.041,.048,.043,.024],.49])
	var strap:=wrist.lerp(arm,.025)
	var dir:=(palm-wrist).normalized()
	paths.append([8,[strap-dir*.005,strap,strap+dir*.011,strap+dir*.014],[.037,.04,.038,.034],.89])
	var stud:=strap+Vector3(.008,-.006,.034)
	paths.append([7,[stud,stud+Vector3.BACK*.003,stud+Vector3.BACK*.004],[.005,.005,.003],1.0])
	for j in 5:
		var thumb:=j==4
		var i:=37+(3 if thumb else -3)
		var row:=62+(3 if thumb else 8-5*j)
		var ix:=row*111+i
		var q: Vector3=mesh.posed[ix]
		var dx: Vector3=mesh.posed[ix+1]-mesh.posed[ix-1]
		var dy: Vector3=mesh.posed[ix+111]-mesh.posed[ix-111]
		var n:=dx.cross(dy).normalized()
		var rad:=.011 if thumb else .009-.0004*j
		var gap: float=g.region.pad_offset_m
		var spread:=Vector3(.030 if thumb else .016,.004 if thumb else .030-.009*j,.009 if thumb else .003)*(1-k)
		# Slide across material coordinates during approach only. Contact locks the pad.
		var tip:=q+n*(rad+gap)+off+spread*away
		if g.phase=="hold":
			pad_offset=(tip-q).dot(n)-rad
			min_gap=minf(min_gap,pad_offset)
			max_gap=maxf(max_gap,pad_offset)
		var root:=palm+Vector3(.009-.004*j,.038-.019*j,-.002)
		if thumb:
			root=palm+Vector3(.023,-.015,-.002)
		var pole:=Vector3(1,.02,.25) if thumb else Vector3(-.23,.27,1)
		var joint:=elbow(root,tip,pole,.045 if thumb else .039,.041 if thumb else .043)
		var mid:=elbow(joint,tip,pole,.021,.023)
		var last:=tip+(tip-mid).normalized()*rad
		paths.append([2,[root.lerp(palm,.56),root,root.lerp(joint,.6),joint,mid,tip,tip.lerp(last,.72),last],[rad*1.52,rad*1.35,rad*1.16,rad*1.16,rad*1.04,rad,rad*.72,rad*.04],1.0])
