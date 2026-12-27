extends SceneTree
## Make an offline contact sheet directly from the same art used on the bottles.
const Labels := preload("res://experiments/saloon_realism/variant/labels.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or FileAccess.file_exists(args[0]):
		push_error("Supply a fresh absolute PNG path")
		quit(2)
		return
	var labels := Labels.new()
	var page := Image.create(1500,1395,false,Image.FORMAT_RGBA8)
	page.fill(Color("201e1b"))
	var i := 0
	for k in labels.CUTS:
		for j in labels.CUTS[k].size():
			var mat := labels.paper(k,j)
			assert(mat == labels.paper(k,j))
			var img := labels._draw(labels.CUTS[k][j])
			var p := Vector2i(i%4*375+19,floori(i/4.0)*465+20)
			img.resize(336,420,Image.INTERPOLATE_LANCZOS)
			page.blend_rect(img,Rect2i(0,0,336,420),p)
			i += 1
	assert(i==11 and labels.cache.size()==i)
	var badge := Image.new()
	var art := '<svg width="320" height="400" xmlns="http://www.w3.org/2000/svg">'
	art += labels._line("SALT CREEK",166,260,36,1,"ead4a5")
	art += labels._line("TRADE CARDS",219,187,14,1,"bc9a5c")+"</svg>"
	if badge.load_svg_from_string(art)!=OK:
		quit(2)
		return
	page.blend_rect(badge,Rect2i(0,0,320,400),Vector2i(1153,963))
	page.resize(1000,930,Image.INTERPOLATE_LANCZOS)
	var rc := page.save_png(args[0])
	print("LABELS ",i," status ",rc)
	quit(0 if rc == OK else 2)
