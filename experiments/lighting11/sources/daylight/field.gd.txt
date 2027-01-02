extends CompositorEffect
## Occidental daylight experiment. All GPU state belongs to the render thread.
## Godot integration: https://docs.godotengine.org/en/stable/tutorials/rendering/compositor.html
## https://docs.godotengine.org/en/stable/classes/class_compositoreffect.html
const PROBES := 26 * 20 * 44
const GRID := Vector3i(130,100,220)
var rd: RenderingDevice
var sources: Array[String] = []
var shaders: Array[RID] = []
var pipelines: Array[RID] = []
var field: RID
var grid: RID
var nearest: RID
var params: PackedByteArray
var passes := 1
var done := 0
var frames := 0
var error := ""
var reading := {}
var upload := PackedByteArray()
var moving := false
var detail := true
var local_from_world: Transform3D
var lens_range: Vector2
var history: RID
var generation := 0
var dirty_min := Vector3i.ZERO
var dirty_end := GRID
var members := []
var snapshot := PackedByteArray()
var last_pose: Transform3D
var first_frame := 0
var material_field := false
var atlas: RID
var sun_params := PackedByteArray()
var sun_field: RID
var samples: RID
var sample_bytes := 0
var mode := 0
var temporal := false
var adaptive := false
# Lighting 11 only. The comparison shaders and readbacks never run in the gate.
var gate := false
var gate_index := -1
var gate_update
var gate_mode := -1
var gate_cpu := {}
var gate_probes := {}

func _gate_upload() -> void:
	var next = gate_update
	var carry := true
	for key in next.geometry:
		if geometry.get(key)!=next.geometry[key]:
			carry = false
	dirty.fill(0)
	var lost := 0
	for key in geometry:
		if not next.geometry.has(key):
			var bit: int = key.hash() & 1023
			dirty[bit>>3] |= 1<<(bit&7)
			lost += 1
	gate_mode = 2 if carry and lost<=16 else 0
	var a: PackedByteArray = next.solid_data.to_byte_array()
	var b: PackedByteArray = next.bin_data.to_byte_array()
	if a.size()>solid_capacity or b.size()>bin_capacity:
		error = "Unexpected increase in geometry"
		return
	for pair in [[solids,a],[bins,b],[grid,next.upload],[removed,dirty]]:
		if rd.buffer_update(pair[0],0,pair[1].size(),pair[1])!=OK:
			error = "Board upload failed"
			return
	geometry = next.geometry
	gate_update = null
	done = 0

var solid_capacity := 0
var bin_capacity := 0
var member_bits := false
var cold_only := false
var member_tags := {}
const MEMBER_WORDS := 224 # 7,168 slots for this building, fail on overflow.

var geometry := {}
var seed_light := PackedByteArray()
var seed_paths := PackedByteArray()
var dirty := PackedByteArray()
var paths: Array[RID] = []
var removed: RID
var control_samples: RID
var control_history: Array[RID] = []
var timings := {}
var temporal_frames := 0
var previous_camera := PackedByteArray()
var light_buffers: Array[RID] = []
var sample_size := Vector2i.ZERO
var gather := false
var solid_data := PackedFloat32Array()
var bin_data := PackedInt32Array()
var solids: RID
var bins: RID
const BIN_SIZE := Vector3i(57,48,84)

func mask_stride() -> int:
	return 4*MEMBER_WORDS if member_bits else 128

# Index the real oriented members. The conservative bounds only select
# candidates. The shader intersects the original boxes in member space.
func _index_member(m, box: AABB, pigment: int, buckets: Dictionary) -> void:
	var t: Transform3D = m.transform
	var q := t.basis.get_rotation_quaternion().normalized()
	var p := t.origin
	var h: Vector3 = m.size*0.5
	# Three vec4s per solid.
	var id := int(solid_data.size()/12.0)
	var tag := 0
	if adaptive:
		var key := String(m.member_id)
		if geometry.has(key):
			error = "Duplicate solar member"
			return
		geometry[key] = [t,m.size,pigment]
		tag = key.hash() & 1023
	solid_data.append_array([p.x,p.y,p.z,float(tag),h.x,h.y,h.z,float(pigment),q.x,q.y,q.z,q.w])
	var lo := Vector3i(((box.position+Vector3.ONE*2.9999)*3.).floor())
	var hi := Vector3i(((box.end+Vector3.ONE*3.0001)*3.).ceil())
	if lo!=lo.max(Vector3i.ZERO) or hi!=hi.min(BIN_SIZE):
		error = "Member exceeds Lighting 07 index"
		return
	for z in range(lo.z,hi.z):
		for y in range(lo.y,hi.y):
			var start := BIN_SIZE.x*(y+BIN_SIZE.y*z)
			for x in range(lo.x,hi.x):
				if not buckets.has(start+x):
					buckets[start+x] = []
				buckets[start+x].append(id)

func _pack_bins(buckets: Dictionary) -> void:
	var count := BIN_SIZE.x*BIN_SIZE.y*BIN_SIZE.z
	bin_data.resize(count+1)
	var cursor := count+1
	for i in count:
		bin_data[i] = cursor
		if buckets.has(i):
			cursor += buckets[i].size()
	bin_data[count] = cursor
	bin_data.resize(cursor)
	for cell in buckets:
		var pos := bin_data[cell]
		for id in buckets[cell]:
			bin_data[pos] = id
			pos += 1

# Only deletions can use the old hit set. A new or moved solid can
# intercept a formerly clear path, so invalidate everything in that case.
func inherit_history(last: Dictionary) -> Dictionary:
	dirty.resize(mask_stride())
	if member_bits:
		if geometry.size()>MEMBER_WORDS*32:
			error = "Solar member mask capacity exceeded"
			return {"carry":false,"reason":"overflow"}
		var keys := geometry.keys()
		keys.sort()
		for i in keys.size():
			member_tags[keys[i]] = i
		_set_member_bits()
	if last.is_empty() or last.sun!=sun_params or last.size!=sample_size:
		return {"carry":false,"reason":"initial or lighting cut"}
	for key in geometry:
		if last.geometry.get(key)!=geometry[key]:
			return {"carry":false,"reason":"added or changed solid"}
	var tags := []
	for key in last.geometry:
		if geometry.has(key):
			continue
		var tag: int = last.member_tags[key] if member_bits else key.hash() & 1023
		tags.append(tag)
		dirty[tag>>3] |= 1<<(tag&7)
	if tags.size()>16:
		return {"carry":false,"reason":"large release","removed":tags.size()}
	# Keep the same slots after deletions, including holes in the numbering.
	if member_bits:
		member_tags = last.member_tags
		_set_member_bits()
	seed_light = last.light
	seed_paths = last.paths
	previous_camera = last.camera
	return {"carry":true,"tags":tags,"removed":tags.size()}

func _set_member_bits() -> void:
	# geometry preserves the insertion order of the packed solid buffer.
	var offset := 3
	for key in geometry:
		solid_data[offset] = float(member_tags[key])
		offset += 12

func gather_slice(first: int, count: int, voxel: bool, batches: int, pipeline := 2) -> void:
	var bindings: Array[RDUniform] = []
	for resource in [samples,solids,bins,grid]:
		bindings.append(_uniform(bindings.size(),RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,resource))
	if pipeline==5:
		bindings.append(_uniform(4,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,paths[1-temporal_frames%2]))
	var push := sun_params.duplicate()
	push.append_array(PackedInt32Array([first,sample_bytes>>6,int(voxel),batches]).to_byte_array())
	_dispatch(pipeline,bindings,push,Vector3i(count,1,1))

func temporal_pass(control := false) -> void:
	var selective := adaptive and not control
	var old := temporal_frames%2
	var buffers := control_history if control else light_buffers
	var items: Array[RDUniform] = []
	for resource in [samples,buffers[old],buffers[1-old]]:
		items.append(_uniform(items.size(),RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,resource))
	var mode_id := int(temporal_frames>0 and not cold_only)
	if selective:
		for resource in [paths[old],paths[1-old],removed]:
			items.append(_uniform(items.size(),RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,resource))
		if temporal_frames==0 and not seed_light.is_empty():
			mode_id = 2
	if gate_mode>=0:
		mode_id = gate_mode
		gate_mode = -1
	var push := (params if mode_id==0 else previous_camera).slice(0,80)
	push.append_array(PackedInt32Array([sample_size.x,sample_size.y,mode_id,2]).to_byte_array())
	var dims := Vector3i((sample_size.x+7)>>3,(sample_size.y+7)>>3,1)
	if selective:
		_dispatch(6,items,push,dims)
	gather_slice(0,sample_bytes>>6,false,temporal_frames,5 if selective else 3)
	for spatial in 2:
		push.encode_s32(92,spatial)
		_dispatch(6 if selective else 4,items,push,dims)
	if not control:
		previous_camera = params
		temporal_frames += 1

# Paired diagnostic on identical depth samples, with separate history.
func _compare() -> void:
	var current := samples
	if rd.buffer_copy(current,control_samples,0,0,sample_bytes)!=OK:
		error = "Failed to copy receivers"
		return
	var key := "solar-%d-"%temporal_frames
	samples = control_samples
	rd.capture_timestamp(key+"08-start")
	temporal_pass(true)
	rd.capture_timestamp(key+"08-end")
	samples = current
	rd.capture_timestamp(key+"09-start")
	temporal_pass()
	rd.capture_timestamp(key+"09-end")

func collect() -> void:
	var starts := {}
	for i in rd.get_captured_timestamps_count():
		var name := rd.get_captured_timestamp_name(i)
		if not name.begins_with("solar-"):
			continue
		var time := rd.get_captured_timestamp_gpu_time(i)
		if name.ends_with("-start"):
			starts[name.trim_suffix("-start")] = time
		var tag := name.trim_suffix("-end")
		if name.ends_with("-end") and starts.has(tag):
			timings[tag] = (time-starts[tag])/1e6

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE
	needs_normal_roughness = true
	access_resolved_color = true
	access_resolved_depth = true

func prepare(path: String, building: Node3D, camera: Camera3D, size: Vector2i) -> Dictionary:
	var trace := FileAccess.get_file_as_string(path.path_join("trace.glsl"))
	if not sun_params.is_empty():
		trace = trace.replace("#version 450","#version 450\n#define SUN_RETURN 1")
		sample_bytes = (size.x >> 3)*(size.y >> 3)*64
	if material_field:
		trace = trace.replace("#version 450","#version 450\n#define MATERIAL_RECEIVERS 1")
	sources.append(trace)
	if not material_field:
		var resolve := FileAccess.get_file_as_string(path.path_join("resolve.glsl"))
		if not sun_params.is_empty():
			resolve = resolve.replace("#version 450","#version 450\n#define SUN_RETURN 1")
		sources.append(resolve)
	if gather:
		var rays := FileAccess.get_file_as_string(path.path_join("gather.glsl"))
		sources.append(rays)
		if temporal:
			sample_size = Vector2i(size.x>>3,size.y>>3)
			sources.append(rays.replace("#version 450","#version 450\n#define TEMPORAL_RAYS 1"))
			sources.append(FileAccess.get_file_as_string(path.path_join("temporal.glsl")))
			if cold_only:
				for i in [3,4]:
					sources[i] = sources[i].replace("#version 450","#version 450\n#define COLD_ONLY 1")
			if adaptive:
				var defs := "#version 450\n#define ADAPTIVE 1"
				if member_bits:
					defs += "\n#define MEMBER_BITS 1\n#define PATH_WORDS %d"%MEMBER_WORDS
				for i in [3,4]:
					sources.append(sources[i].replace("#version 450",defs))
	var buckets := {}
	var then := Time.get_ticks_usec()
	var cells := PackedInt32Array()
	cells.resize(GRID.x*GRID.y*GRID.z)
	var skipped := 0
	var painted := 0
	for m in building.get_members():
		if m.broken or m.kind == &"glass":
			skipped += 1
			continue
		var bounds: AABB = m.transform * AABB(-m.size*0.5,m.size)
		var lo := Vector3i((bounds.position*10.0+Vector3.ONE*0.0001).floor()).clamp(Vector3i.ZERO,GRID)
		var hi := Vector3i((bounds.end*10.0-Vector3.ONE*0.0001).ceil()).clamp(Vector3i.ZERO,GRID)
		var pigment := 1
		match String(m.wood):
			"floor": pigment = 2
			"dark_trim","iron": pigment = 3
			"stone": pigment = 4
			"saloon_red","painted_rust": pigment = 5
		if gather:
			_index_member(m,bounds,pigment,buckets)
		if moving and lo.x < hi.x and lo.y < hi.y and lo.z < hi.z:
			members.append([m.member_id,lo,hi,pigment])
		for z in range(lo.z,hi.z):
			for y in range(lo.y,hi.y):
				var row := GRID.x*(y+GRID.y*z)
				for x in range(lo.x,hi.x):
					if cells[row+x] == 0:
						painted += 1
					cells[row+x] = pigment
	if gather:
		_pack_bins(buckets)
	upload = cells.to_byte_array()
	local_from_world = building.global_transform.affine_inverse()
	lens_range = Vector2(camera.near,camera.far)
	var k := tan(deg_to_rad(camera.fov)*0.5)
	_camera(camera.global_transform,Vector2(k*float(size.x)/size.y,k))
	generation = 1 if moving else 0
	return {"skipped":skipped,"solid_cells":painted,"stamp_ms":(Time.get_ticks_usec()-then)*0.001,
		"control_bytes":3*sample_bytes if adaptive else 0,
		"buffer_bytes":upload.size()+(mask_stride()*(1+2*(sample_bytes>>6)) if adaptive else 0)+(2*sample_bytes if temporal else 0)+4*(solid_data.size()+bin_data.size())+PROBES*48+(PROBES*16 if moving else 16)
			+ (PROBES*96+sample_bytes if sample_bytes else 0),"probes":PROBES}

func _camera(pose: Transform3D, scale: Vector2) -> void:
	var view := local_from_world*pose
	last_pose = view
	var data := PackedFloat32Array()
	for column in [view.basis.x,view.basis.y,view.basis.z,view.origin]:
		data.append_array([column.x,column.y,column.z,0.0])
	data[15] = 1.0
	data.append_array([scale.x,scale.y,lens_range.x,lens_range.y])
	data.append_array([1.0 if moving and detail else 0.0,float(mode),0.0,0.0])
	params = data.to_byte_array()

# Main thread, after a release. Keep the original stamp order so a broken
# board cannot erase a surviving stud that shared one of its cells.
func damage(building: Node3D) -> Dictionary:
	var then := Time.get_ticks_usec()
	# Western may replace a sleeping member's Node while debris settles.
	# Look up current state by lasting ID, never retain the transient object.
	var attached := {}
	for m in building.get_members():
		if not m.broken:
			attached[m.member_id] = true
	var lo := GRID
	var hi := Vector3i.ZERO
	var keep := []
	for item in members:
		if not attached.has(item[0]):
			lo = lo.min(item[1])
			hi = hi.max(item[2])
		else:
			keep.append(item)
	var count := members.size()-keep.size()
	if count==0:
		return {}
	members = keep
	var size := hi-lo
	var cells := PackedInt32Array()
	cells.resize(size.x*size.y*size.z)
	for item in keep:
		var start := lo.max(item[1])-lo
		var end := hi.min(item[2])-lo
		if start.x>=end.x or start.y>=end.y or start.z>=end.z:
			continue
		for z in range(start.z,end.z):
			for y in range(start.y,end.y):
				var row := size.x*(y+size.y*z)
				for x in range(start.x,end.x):
					cells[row+x] = item[3]
	var bytes := cells.to_byte_array()
	RenderingServer.call_on_render_thread(_patch.bind(lo,hi,bytes))
	return {"members":count,"bytes":bytes.size(),"rows":size.y*size.z,
		"stamp_ms":(Time.get_ticks_usec()-then)*.001}

func _patch(lo: Vector3i, hi: Vector3i, bytes: PackedByteArray) -> void:
	var width := (hi.x-lo.x)*4
	var offset := 0
	for z in range(lo.z,hi.z):
		for y in range(lo.y,hi.y):
			var dest := 4*(lo.x+GRID.x*(y+GRID.y*z))
			rd.buffer_update(grid,dest,width,bytes.slice(offset,offset+width))
			offset += width
	# Union changes that arrive before a render callback.
	dirty_min = lo if done>0 else lo.min(dirty_min)
	dirty_end = hi if done>0 else hi.max(dirty_end)
	generation += 1
	done = 0

func _setup() -> void:
	rd = RenderingServer.get_rendering_device()
	for source in sources:
		var code := RDShaderSource.new()
		code.source_compute = source
		var spirv := rd.shader_compile_spirv_from_source(code)
		if not spirv.compile_error_compute.is_empty():
			error = spirv.compile_error_compute
			push_error(error)
			return
		var shader := rd.shader_create_from_spirv(spirv)
		shaders.append(shader)
		pipelines.append(rd.compute_pipeline_create(shader))
	grid = rd.storage_buffer_create(upload.size(),upload)
	field = rd.storage_buffer_create(PROBES*48)
	history = rd.storage_buffer_create(PROBES*16 if moving else 16)
	if sample_bytes>0:
		sun_field = rd.storage_buffer_create(PROBES*96)
		samples = rd.storage_buffer_create(sample_bytes)
		if temporal:
			for i in 2:
				light_buffers.append(rd.storage_buffer_create(sample_bytes,seed_light if i==0 else PackedByteArray()))
				if adaptive:
					paths.append(rd.storage_buffer_create(mask_stride()*(sample_bytes>>6),seed_paths if i==0 else PackedByteArray()))
					control_history.append(rd.storage_buffer_create(sample_bytes))
			if adaptive:
				removed = rd.storage_buffer_create(mask_stride(),dirty)
				control_samples = rd.storage_buffer_create(sample_bytes)
	if gather:
		solid_capacity = solid_data.size()*4
		bin_capacity = bin_data.size()*4
		solids = rd.storage_buffer_create(solid_data.size()*4,solid_data.to_byte_array())
		bins = rd.storage_buffer_create(bin_data.size()*4,bin_data.to_byte_array())
		solid_data.clear()
		bin_data.clear()
	if material_field:
		var fmt := RDTextureFormat.new()
		fmt.width = 26
		fmt.height = 20*44*4
		fmt.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
		fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		atlas = rd.texture_create(fmt,RDTextureView.new())
		if not atlas.is_valid():
			error = "Material field allocation failed"
			push_error(error)
			return
	nearest = rd.sampler_create(RDSamplerState.new())
	upload.clear()

func _uniform(slot: int, type: int, resource: RID) -> RDUniform:
	var u := RDUniform.new()
	u.binding = slot
	u.uniform_type = type
	if type == RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE:
		u.add_id(nearest)
	u.add_id(resource)
	return u

func _dispatch(index: int, items: Array[RDUniform], data: PackedByteArray, dims: Vector3i) -> void:
	var bindings := UniformSetCacheRD.get_cache(shaders[index],0,items)
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list,pipelines[index])
	rd.compute_list_bind_uniform_set(list,bindings,0)
	rd.compute_list_set_push_constant(list,data,data.size())
	rd.compute_list_dispatch(list,dims.x,dims.y,dims.z)
	rd.compute_list_end()

func _trace_pass() -> void:
	var a := dirty_min
	var h := dirty_end
	var bindings: Array[RDUniform] = [_uniform(0,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,grid),
		_uniform(1,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,field),
		_uniform(2,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,history)]
	if material_field:
		bindings.append(_uniform(3,RenderingDevice.UNIFORM_TYPE_IMAGE,atlas))
	var batch := PackedInt32Array([done,passes,0,0,a.x,a.y,a.z,generation,h.x,h.y,h.z,
		int(generation>1)]).to_byte_array()
	if sun_field.is_valid():
		bindings.append(_uniform(3,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,sun_field))
		batch.append_array(sun_params)
	_dispatch(0,bindings,batch,Vector3i(26,20,44))
	done += 1
	first_frame = frames+1

func _render_callback(_stage: int, render_data: RenderData) -> void:
	if not error.is_empty():
		return
	if not rd:
		_setup()
		if not error.is_empty():
			return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	var size := buffers.get_internal_size()
	if size == Vector2i.ZERO:
		return
	var stamp := gate and gate_index>=0
	var tag := "solar-%d-"%gate_index
	if gate:
		collect()
	if stamp:
		rd.capture_timestamp(tag+"total-start")
		if gate_update!=null:
			var begin := Time.get_ticks_usec()
			rd.capture_timestamp(tag+"upload-start")
			_gate_upload()
			rd.capture_timestamp(tag+"upload-end")
			gate_cpu[gate_index] = (Time.get_ticks_usec()-begin)*.001
			if error!="":
				return
	if done < passes:
		if stamp:
			gate_probes[gate_index] = done+1
			rd.capture_timestamp(tag+"probes-start")
		_trace_pass()
		if stamp:
			rd.capture_timestamp(tag+"probes-end")
	if done == passes or gate:
		if material_field:
			frames += 1
			return
		if moving:
			var scene := render_data.get_render_scene_data()
			var projection := scene.get_cam_projection()
			_camera(scene.get_cam_transform(),Vector2(1.0/absf(projection.x.x),1.0/absf(projection.y.y)))
		var bindings: Array[RDUniform] = [_uniform(0,RenderingDevice.UNIFORM_TYPE_IMAGE,buffers.get_color_layer(0)),
			_uniform(1,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,buffers.get_depth_layer(0)),
			_uniform(2,RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE,buffers.get_texture("forward_clustered","normal_roughness")),
			_uniform(3,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,field)]
		if sun_field.is_valid():
			bindings.append(_uniform(4,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,sun_field))
			bindings.append(_uniform(5,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,samples))
			bindings.append(_uniform(6,RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,grid))
		if temporal:
			if stamp:
				rd.capture_timestamp(tag+"extract-start")
			var extract := params.duplicate()
			extract.encode_float(84,5.)
			_dispatch(1,bindings,extract,Vector3i(ceili(size.x/8.0),ceili(size.y/8.0),1))
			if stamp:
				rd.capture_timestamp(tag+"extract-end")
				rd.capture_timestamp(tag+"trace-start")
			if adaptive and not gate:
				_compare()
			else:
				temporal_pass()
			if stamp:
				rd.capture_timestamp(tag+"trace-end")
		if stamp:
			rd.capture_timestamp(tag+"resolve-start")
		if gate:
			params.encode_float(88,float(passes)/float(done))
		_dispatch(1,bindings,params,
			Vector3i(ceili(size.x/8.0),ceili(size.y/8.0),1))
		if stamp:
			rd.capture_timestamp(tag+"resolve-end")
			rd.capture_timestamp(tag+"total-end")
		frames += 1

func read_field() -> void:
	if not field.is_valid():
		return
	snapshot = rd.buffer_get_data(field)
	var data := snapshot.to_float32_array()
	var count := 0
	var sky := 0.0
	var bounce := 0.0
	var patch := 0.0
	var samples := 0
	for i in PROBES:
		var j := i*12
		if data[j+3] < 0.99:
			continue
		count += 1
		sky += data[j+7]
		bounce += data[j+5]
		var z := floori(i/520.0)
		var y := floori(i/26.0)%20
		if i%26 in [21,22,23] and y in [4,5,6] and z in [11,12,13]:
			patch += data[j+7]
			samples += 1
	reading = {"valid":count,"sky_fraction":sky/maxi(count,1),"green_bounce":bounce/maxi(count,1),
		"patch_sky":patch/maxi(samples,1),"patch_count":samples,"applied_frames":frames}
	if material_field:
		# Check the entire half-float atlas once, outside the measured frames.
		var packed := rd.texture_get_data(atlas,0)
		var residual := 0.
		for i in PROBES:
			for j in 12:
				var offset := (PROBES*(j>>2)+i)*8+(j%4)*2
				var value := packed.decode_half(offset)
				if j>=8:
					value += packed.decode_half(offset+PROBES*8)
				residual = maxf(residual,absf(value-data[i*12+j]))
		reading.merge({"atlas_error":residual,"checked_values":PROBES*12})
	if moving:
		var tags := rd.buffer_get_data(history).to_int32_array()
		var changed := 0
		for i in PROBES:
			changed += int(tags[4*i+2]==generation)
		reading.merge({"retraced":changed,"generation":generation,"first_frame":first_frame})

func release() -> void:
	if rd:
		for rid in [grid,field,history,nearest,atlas,sun_field,samples,solids,bins,removed,control_samples]+light_buffers+paths+control_history+shaders:
			if rid.is_valid():
				rd.free_rid(rid)
