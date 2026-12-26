extends RefCounted
## Display transform after the original tone mapper. Keep exposure fixed.
const LENS := preload("res://experiments/saloon_realism/variant/lens.gdshader")
var camera: Camera3D
var saved: Environment
var layer: CanvasLayer


static func ramp(hour: float) -> ImageTexture:
	# A monotone toe and a gentle shoulder. Ease red out of the darkest
	# timber, preserve warmth in skin, let the wick approach a warm white.
	var low := Color(0.005,0.012,0.024) if hour >= 18.0 else Color(0.005,0.012,0.019)
	var mid := Color(0.039,0.043,0.038) if hour >= 18.0 else Color(0.013,0.018,0.023)
	var white := Color(0.985,0.973,0.947)
	var image := Image.create(256,1,false,Image.FORMAT_RGB8)
	for i in 256:
		var x := i/255.0
		var toe := pow(1.0-x,4)
		var shoulder := pow(x,5)
		var color := Color(x,x,x) + low*toe + mid*(4*x*(1-x))
		var slope := 0.093 * x * (1.0-x) * (2.0*x-1.0)
		color += Color(slope,slope,slope)
		color -= (Color.WHITE-white)*shoulder
		color.a = 1.0
		image.set_pixel(i,0,color)
	return ImageTexture.create_from_image(image)


func install(cam: Camera3D, hour: float) -> void:
	assert(not is_instance_valid(layer))
	camera = cam
	saved = cam.environment
	var source := saved if saved else cam.get_world_3d().environment
	var corrected := source.duplicate() as Environment if source else Environment.new()
	corrected.adjustment_enabled = true
	corrected.adjustment_saturation = 0.88 if hour >= 18.0 else 0.93
	corrected.adjustment_color_correction = ramp(hour)
	camera.environment = corrected
	layer = CanvasLayer.new()
	layer.layer = -1
	cam.get_viewport().add_child(layer)
	var lens := ColorRect.new()
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = LENS
	mat.set_shader_parameter("falloff",0.16 if hour >= 18.0 else 0.12)
	lens.material = mat
	layer.add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func restore() -> void:
	if is_instance_valid(layer):
		layer.free()
	if is_instance_valid(camera):
		camera.environment = saved
	camera = null
	saved = null
