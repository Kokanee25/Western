extends SceneTree
const Grip=preload("grip.gd")
const Swatch=preload("panel.gd")
const Hand=preload("study_hand.gd")
func stats(samples: Array) -> Dictionary:
	samples.sort()
	var count:=samples.size()
	return {"mean_us":float(samples.reduce(func(a,b):return a+b,0))/count,"p50_us":samples[count/2],"p95_us":samples[int(.95*count)],"p99_us":samples[int(.99*count)],"max_us":samples[-1],"ticks":count}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var mem:=OS.get_static_memory_usage()
	var start:=Time.get_ticks_usec()
	var swatch=Swatch.new()
	var g=Grip.new()
	var hand=Hand.new()
	if not swatch.load_fixture(g):
		quit(1)
		return
	var result={"setup_us":Time.get_ticks_usec()-start,"resident_delta_bytes":OS.get_static_memory_usage()-mem,"peak_over_start_bytes":OS.get_static_memory_peak_usage()-mem}
	g.begin(1,Vector3.ZERO,true,0)
	for mode in ["probes","full_cpu"]:
		var timings: Array=[]
		for j in 1150:
			var before:=Time.get_ticks_usec()
			g.step(1./60,1,Vector3(.024*sin(j*.04),0,.024))
			swatch.deform(g,mode=="probes")
			hand.track(g,swatch)
			if j>=150:
				timings.append(Time.get_ticks_usec()-before)
		result[mode]=stats(timings)
	var demo:=preload("demo.gd").new()
	root.add_child(demo)
	demo.set_process(false)
	var total: Array=[]
	for j in 500:
		var then:=Time.get_ticks_usec()
		demo._process(1./60)
		if j==0:
			result.first_demo_us=Time.get_ticks_usec()-then
		if j>=100:
			total.append(Time.get_ticks_usec()-then)
	result.demo_cpu=stats(total)
	print(JSON.stringify(result))
	quit()
