class_name InstanceUniforms
## The shader instance-variable buffer (#1260): Godot gives every drawn instance whose material
## (surface, override, overlay or a next pass) declares any `instance uniform` its own block of 16
## slots (ShaderLanguage::MAX_INSTANCE_UNIFORM_INDICES) in the global shader-parameter buffer, set
## or not, seen or not, for as long as it is in the world. The buffer is
## rendering/limits/global_shader_variables/buffer_size slots (default 65,536) on Vulkan, but the
## compatibility renderer keeps it in a uniform buffer, clamped to the hardware's largest (64 KB on
## llvmpipe and many GPUs: 4,096 slots, so 256 instances less the globals). Past it, each new one
## logs "Too many instances using shader instance variables" and draws with garbage; lavapipe then
## crashed compiling a shader (docs/playtests/2026-11-25-saloon-b-night.md).
## So per-member variation lives in the mesh (vertex colour, CUSTOM), a shared material or
## MultiMesh custom data, and instance uniforms are kept for the few things that change while
## drawn (fire, smoke, a lit lamp's chimney, the cards in your hand, a sleeve's sway).
## `census` counts them; tests/test_instance_uniforms.gd holds a room under 80 % of the 4,096.

const SLOTS_PER_INSTANCE := 16
## The smallest buffer any renderer the game runs on gives (64 KB / 16 B a slot).
const HARD_SLOTS := 4096

static var _has: Dictionary = {}  # Shader -> bool


## Whether a shader (with its includes) declares an instance uniform.
static func shader_has(sh: Shader) -> bool:
	if sh == null:
		return false
	if _has.has(sh):
		return _has[sh]
	var r := _code_has(sh.code, {})
	_has[sh] = r
	return r


static func _code_has(code: String, seen: Dictionary) -> bool:
	for line in code.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("//"):
			continue
		if l.begins_with("instance uniform") or l.contains(" instance uniform "):
			return true
		if l.begins_with("#include"):
			var path := l.get_slice("\"", 1)
			if path != "" and not seen.has(path) and ResourceLoader.exists(path):
				seen[path] = true
				var inc := load(path) as ShaderInclude
				if inc and _code_has(inc.code, seen):
					return true
	return false


## The instance-uniform shader of a material or its next passes, or null.
static func material_shader(m: Material) -> Shader:
	var depth := 0
	while m != null and depth < 8:
		if m is ShaderMaterial and shader_has((m as ShaderMaterial).shader):
			return (m as ShaderMaterial).shader
		m = m.next_pass
		depth += 1
	return null


## The instance-uniform shader that makes this instance take a block, or null.
static func instance_shader(gi: GeometryInstance3D) -> Shader:
	for m in [gi.material_override, gi.material_overlay]:
		var s := material_shader(m)
		if s:
			return s
	var mesh: Mesh = null
	if gi is MeshInstance3D:
		var mi := gi as MeshInstance3D
		mesh = mi.mesh
		if mesh:
			for i in mesh.get_surface_count():
				var s := material_shader(mi.get_surface_override_material(i))
				if s:
					return s
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh:
		mesh = (gi as MultiMeshInstance3D).multimesh.mesh
	if mesh:
		for i in mesh.get_surface_count():
			var s := material_shader(mesh.surface_get_material(i))
			if s:
				return s
	return null


## Every instance under `root` that takes a block: {instances, slots, of (of HARD_SLOTS), by
## (shader file -> count)}. Counts hidden ones too: Godot allocates for every instance in the world.
static func census(root: Node) -> Dictionary:
	var by := {}
	var n := 0
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var s := instance_shader(g as GeometryInstance3D)
		if s == null:
			continue
		n += 1
		var key := s.resource_path.get_file() if s.resource_path != "" else "(built-in)"
		by[key] = int(by.get(key, 0)) + 1
	var slots := n * SLOTS_PER_INSTANCE + globals_slots()
	return {"instances": n, "slots": slots, "of": HARD_SLOTS, "left": HARD_SLOTS - slots, "by": by}


## The global shader uniforms' own slots (project.godot's [shader_globals]), at the buffer's start.
static func globals_slots() -> int:
	var n := 0
	for p in ProjectSettings.get_property_list():
		if String(p.name).begins_with("shader_globals/"):
			n += 1
	return n


static func line(c: Dictionary) -> String:
	return "instance uniforms: %d instances, %d/%d slots (%.0f%%), %d left; %s" % [
			c.instances, c.slots, c.of, 100.0 * c.slots / c.of, c.left, JSON.stringify(c.by)]
