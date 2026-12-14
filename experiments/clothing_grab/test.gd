extends SceneTree
const Grip=preload("grip.gd")
const Swatch=preload("panel.gd")
var events: Array=[]
func _initialize() -> void:
	check_probes()
	var p=Swatch.new()
	var g=Grip.new()
	assert(p.load_fixture(g))
	g.transition.connect(func(e):events.append(e))
	assert(not g.begin(1,Vector3.ONE,true,0))
	assert(not g.begin(1,Vector3.ZERO,false,0))
	assert(not g.begin(1,Vector3.ZERO,true,1))
	assert(g.begin(42,Vector3.ZERO,true,0))
	assert(not g.begin(1,Vector3.ZERO,true,0))
	for i in 180:
		g.step(1.0/60,42,Vector3(1,0,1))
		p.deform(g)
		assert(g.pull.length()<.04301)
	assert(g.phase=="hold" and g.residual.length()>1)
	g.release()
	for i in 65:
		g.step(1.0/60,42,Vector3.ZERO)
		p.deform(g)
	assert(g.phase=="idle" and p.base==p.posed)
	assert(events==[&"contact",&"held",&"released",&"recovered"])
	assert(g.begin(21,Vector3.ZERO,true,0))
	g.step(0.016,22,Vector3.ZERO)
	assert(g.phase=="idle")
	print("PASS binding, selection, reach, state sequence, pull cap, recovery and lost owner")
	quit()

func check_probes() -> void:
	var ref=Swatch.new()
	var fast=Swatch.new()
	var a=Grip.new()
	var b=Grip.new()
	assert(ref.load_fixture(a) and fast.load_fixture(b))
	assert(a.begin(1,Vector3.ZERO,true,0) and b.begin(1,Vector3.ZERO,true,0))
	for j in 135:
		if j==105:
			a.release()
			b.release()
		var request:=Vector3(.034*cos(j*.14),.008,.019)
		a.step(1./24,1,request)
		b.step(1./24,1,request)
		ref.deform(a)
		fast.deform(b,true)
		for slot in fast.probes:
			var i: int=fast.ids[slot]
			assert(fast.posed[i].is_equal_approx(ref.posed[i]))
		assert(a.frame.is_equal_approx(b.frame))
	assert(fast.posed==fast.base)
	print("PASS contact subset vs all vertices, 135 ticks")
