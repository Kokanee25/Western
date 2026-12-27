extends RefCounted
## Local trade cards for the saloon shelf. Each design makes one mipmapped
## texture at first use. All lettering and engraving paths are drawn here.
const CUTS := {
	"liquor_quart": [
		["RED BLUFF","STRAIGHT RYE","DAWSON DISTILLERY","8a2c1b","ead4a5","371d16",0],
		["DUSK BELL","SOUR MASH","MASON AND SONS","284137","e1d2ab","281f18",1],
		["IRON PASS","BOURBON","COPPER COUNTY","c3944d","352722","f3d99b",2]],
	"liquor_quart_flint": [
		["HIGH PEAK","FINE BRANDY","NORTH VALLEY","203856","ecdbbc","1b2427",2],
		["SADDLE","OLD RYE","CEDAR RIDGE","7c3725","d7b578","351a16",0]],
	"liquor_flask": [["LARK","MALT WHISKEY","BLENDED RESERVE","5d2421","dec79c","341a16",1]],
	"gin_case_bottle": [["KEEL","DRY GIN","LONDON IMPORT","cdac62","153a37","f1e0b8",3]],
	"beer_bottle": [
		["CANYON","LAGER BEER","SALT CREEK","304964","e6d5a9","22242a",0],
		["TRESTLE","BROWN ALE","BREWED IN TOWN","ad642a","f2e0ba","43261d",2]],
	"ginger_beer_bottle": [["HOPPER","GINGER BEER","BOTANICAL BREW","357159","ede0be","283827",4]],
	"bitters_bottle": [["FENN","BITTERS","AROMATIC ROOTS","782722","ebbd77","4c2219",4]]
}
# Uppercase slab letters on a five by eight em grid. Paths wind around the
# counters in opposite directions so the cutouts also work on dark stocks.
const TYPE := {
	"A":"M0 8V7H.4L1.8 0H3.3L4.7 7H5V8H2.9V7H3.3L3.1 5.6H1.9L1.7 7H2.2V8Z M2 4.5H3L2.5 1.6Z",
	"B":"M0 0H3Q4.9 0 4.9 2Q4.9 3.5 3.9 3.9Q5 4.4 5 5.9Q5 8 3 8H0V7H.5V1H0Z M2 1.1V3.4H2.7Q3.5 3.4 3.5 2.2Q3.5 1.1 2.7 1.1Z M2 4.5V6.9H2.7Q3.5 6.9 3.5 5.7Q3.5 4.5 2.7 4.5Z",
	"C":"M4.9 0V3H3.6Q3.5 1.1 2.6 1.1Q1.6 1.1 1.6 4Q1.6 7 2.6 7Q3.5 7 3.6 5H5Q5 8 2.5 8Q0 8 0 4Q0 0 2.4 0Q3.1 0 3.7 .5L4 0Z",
	"D":"M0 0H2.5Q5 0 5 4Q5 8 2.5 8H0V7H.5V1H0Z M2 1.1V6.9H2.4Q3.5 6.9 3.5 4Q3.5 1.1 2.4 1.1Z",
	"E":"M0 0H5V2.5H3.9L3.6 1.1H2V3.4H3.5V4.6H2V6.9H3.6L3.9 5.5H5V8H0V7H.5V1H0Z",
	"F":"M0 0H5V2.6H3.9L3.6 1.1H2V3.5H3.7V4.7H2V7H2.7V8H0V7H.5V1H0Z",
	"G":"M4.9 0V2.8H3.6Q3.5 1.1 2.6 1.1Q1.6 1.1 1.6 4Q1.6 7 2.6 7Q3.4 7 3.4 5H2.6V3.9H5.1V5H4.8V8H4L3.6 7.6Q3 8 2.4 8Q0 8 0 4Q0 0 2.4 0Q3 0 3.7 .5L4 0Z",
	"H":"M0 0H2.3V1H1.8V3.3H3.2V1H2.7V0H5V1H4.6V7H5V8H2.7V7H3.2V4.6H1.8V7H2.3V8H0V7H.4V1H0Z",
	"I":"M.8 0H4.2V1H3.3V7H4.2V8H.8V7H1.7V1H.8Z",
	"K":"M0 0H2.2V1H1.8V3.6L3.4 1H3V0H5V1L3.1 3.7L4.7 7H5V8H2.7V7H3.1L2.1 4.7L1.8 5V7H2.2V8H0V7H.4V1H0Z",
	"L":"M0 0H2.7V1H2V6.9H3.6L3.9 5.1H5V8H0V7H.5V1H0Z",
	"M":"M0 0H1.8L2.5 3.7L3.2 0H5V1H4.7V7H5V8H3V7H3.4V3.1L2.5 7L1.6 3.1V7H2V8H0V7H.3V1H0Z",
	"N":"M0 0H1.9L3.4 4.5V1H3V0H5V1H4.6V8H3.3L1.6 3V7H2V8H0V7H.4V1H0Z",
	"O":"M0 4Q0 0 2.5 0Q5 0 5 4Q5 8 2.5 8Q0 8 0 4Z M1.5 4Q1.5 7 2.5 7Q3.5 7 3.5 4Q3.5 1 2.5 1Q1.5 1 1.5 4Z",
	"P":"M0 0H2.8Q5 0 5 2.4Q5 4.8 2.8 4.8H2V7H2.7V8H0V7H.5V1H0Z M2 1.1V3.7H2.6Q3.5 3.7 3.5 2.4Q3.5 1.1 2.6 1.1Z",
	"R":"M0 0H2.8Q5 0 5 2.3Q5 4 3.8 4.4L4.7 7H5V8H3.3L2.4 4.7H2V7H2.4V8H0V7H.5V1H0Z M2 1.1V3.5H2.6Q3.5 3.5 3.5 2.3Q3.5 1.1 2.6 1.1Z",
	"S":"M4.7 0V2.5H3.5Q3.3 1.1 2.4 1.1Q1.5 1.1 1.5 1.9C1.5 3.4 5 3.3 5 5.9Q5 8 2.7 8Q1.8 8 1.3 7.5L1 8H.2V5.2H1.5Q1.6 6.9 2.6 6.9Q3.5 6.9 3.5 6C3.5 4.6 0 4.5 0 2.1Q0 0 2.3 0Q3.3 0 3.7 .5L4 0Z",
	"T":"M0 0H5V2.8H4L3.7 1.1H3.25V7H4V8H1V7H1.75V1.1H1.3L1 2.8H0Z",
	"U":"M0 0H2.3V1H1.8V5.8Q1.8 6.9 2.55 6.9Q3.3 6.9 3.3 5.8V1H2.8V0H5V1H4.6V5.8Q4.6 8 2.5 8Q.4 8 .4 5.8V1H0Z",
	"V":"M0 0H2.2V1H1.8L2.6 6L3.4 1H2.9V0H5V1H4.7L3.25 8H1.8L.3 1H0Z",
	"W":"M0 0H2V1H1.6L1.8 4.6L2.5 1L3.2 4.6L3.4 1H3V0H5V1H4.6L4 8H2.9L2.5 5L2.1 8H1L.4 1H0Z",
	"Y":"M0 0H2.3V1H1.9L2.55 3.3L3.3 1H2.9V0H5V1H4.7L3.25 4.6V7H4V8H1V7H1.75V4.6L.3 1H0Z"
}
var cache := {}


func _line(word: String, y: float, width: float, height: float, rise: float, ink: String) -> String:
	var svg := '<g fill="#%s">' % ink
	var dx := width / word.length()
	for i in word.length():
		if word[i] == " ":
			continue
		var x := dx*(i + 0.5) - width*0.5
		var offset := rise*pow(2.0*x/width,2)
		svg += '<path transform="translate(%.2f %.2f) scale(%.4f %.4f)" d="%s"/>' % [
				160+x-dx*0.414,y+offset,dx*0.166,height/8.0,TYPE[word[i]]]
	return svg + '</g>'

func _etching(style: int, ink: String, paper_color: String, accent: String) -> String:
	var svg := '<g transform="translate(160 100)">'
	svg += '<ellipse rx="92" ry="67" fill="#%s"/><ellipse rx="87" ry="62" fill="#%s"/>' % [ink,paper_color]
	svg += '<ellipse rx="82" ry="57" stroke="#%s" stroke-width="1.8" fill="none"/>' % ink
	for y in range(-48,49,4):
		var x := int(78.0*sqrt(1.0-pow(float(y)/54.0,2)))
		svg += '<path d="M-%d %dH%d" stroke="#%s" stroke-width="1"/>' % [x,y,x,ink]
	svg += '<circle cx="22" cy="-15" r="22" fill="#%s"/>' % accent
	match style:
		0,2:
			svg += '<path fill="#%s" d="M-78 12L-54 -6L-43 0L-13 -38L12 -5L26 -11L76 16L48 27L4 19L-32 29L-68 24Z"/>' % ink
			svg += '<path fill="#%s" d="M-43 2L-13 -35L-22 -13L-15 -16L-24 7L-20 -7L-33 2L-30 -6Z M-13 -34L-4 -19L-9 -21L8 3Z M13 -3L28 -8L20 -1L28 -2L39 8Z"/>' % paper_color
			if style == 2:
				svg += '<path fill="#%s" d="M-71 3L-62 -8H-54L-50 3H-48L-48 -12H-53V-18H-30V-13H-33V-6H-10L-13 -22H-2L-4 -6H5V1H9V8H-70Z"/>' % accent
				svg += '<path fill="#%s" d="M-66 9H72V15H-66Z M-36 13L-18 36L-6 13H-1L-18 45L-41 13Z M0 13L18 37L31 13H36L18 45L-5 13Z"/>' % ink
			else:
				for x in [-58,-44,35,53]:
					svg += '<path fill="#%s" transform="translate(%d -3)" d="M0 -23L-8 -5H-4L-12 10H-7L-16 24H-2V35H2V24H15L7 10H12L4 -5H8Z"/>' % [ink,x]
		1:
			svg += '<path fill="#%s" d="M-70 22L-39 5L-8 10Q1 -12 9 -13L46 -22L26 -11L9 -6Q40 -4 58 26Q39 14 25 16L11 15L-8 25L-19 23L-31 30L-29 23Z M-13 7L-29 4L-64 -29L-28 -19L-6 -3Z"/>' % ink
		3:
			svg += '<path fill="#%s" d="M-70 10L62 14L32 35L-40 30Z M-7 -48H-3V12H-7Z M-12 -43Q-46 -26 -57 2L-15 6Q-26 -17 -12 -43Z M3 -41L57 6L6 7Q18 -20 3 -41Z M-3 -48L26 -42L-3 -37Z"/>' % ink
		4:
			svg += '<path stroke="#%s" stroke-width="4" fill="none" d="M-36 42Q-23 9 22 -42 M-19 12Q12 -13 47 -16"/>' % ink
			for n in 5:
				svg += '<path fill="#%s" transform="translate(%d %d)" d="M0 1Q-26 -1 -20 -25Q0 -16 0 1Z M3 3Q16 -11 34 0Q27 17 3 3Z"/>' % [ink,n*11-32,30-14*n]
	# Fine cuts suggest the water reflected below the engraving.
	for i in 6:
		svg += '<path stroke="#%s" stroke-width="2" d="M%d %dh%d"/>' % [paper_color,-45+i*5,20+i*4,82-i*8]
	return svg + '</g>'


func _draw(recipe: Array) -> Image:
	var color: String = recipe[3]
	var paper_color: String = recipe[4]
	var ink: String = recipe[5]
	var style: int = recipe[6]
	var outlines := [
		"M4 53Q4 20 42 20H97Q160 -8 223 20H278Q316 20 316 53V360L285 391H35L4 360Z",
		"M4 65H41Q160 -45 279 65H316V334H281Q160 450 39 334H4Z",
		"M7 27L29 6H291L313 27V373L290 394H29L7 373Z",
		"M4 45L63 8H257L316 45V313L268 364L160 398L52 364L4 313Z",
		"M4 33Q32 38 36 7H284Q288 38 316 33V365Q284 362 283 395H37Q31 363 4 365Z"]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="400" viewBox="0 0 320 400">'
	svg += '<path fill="#%s" d="%s"/>' % [paper_color,outlines[style]]
	for scale in [0.957,0.925,0.898]:
		svg += '<path fill="none" stroke="#%s" stroke-width="%d" transform="translate(160 200) scale(%.3f) translate(-160 -200)" d="%s"/>' % [
				color if scale > 0.95 else ink,5 if scale > 0.95 else 1,scale,outlines[style]]
	svg += _etching(style,ink,paper_color,color)
	for x in [0,1]:
		var flip := 'translate(320 0) scale(-1 1)' if x else 'translate(0 0)'
		svg += '<g transform="%s" fill="#%s">' % [flip,color]
		svg += '<path d="M70 171Q12 118 50 86Q68 70 64 108Q61 89 50 103Q34 114 70 171Z M70 164Q35 151 30 130Q25 162 70 164Z M70 160Q57 131 69 115Q43 126 70 160Z"/>'
		svg += '<path transform="translate(13 126) scale(.52 .58)" d="M32 301Q58 327 109 326Q57 322 38 284Q56 295 76 315Q57 294 57 282Q78 293 83 316Q81 295 91 293Q102 302 94 320L119 326Q65 342 32 301Z"/>'
		svg += '</g>'
	var band := color
	var stock := paper_color
	svg += '<path fill="#%s" d="M8 177Q160 126 312 177V269Q160 218 8 269Z"/>' % band
	svg += '<path stroke="#%s" stroke-width="2" fill="none" d="M14 182Q160 133 306 182M14 259Q160 210 306 259"/>' % stock
	svg += _line(recipe[0],167,269,54,20,stock)
	svg += _line(recipe[1],262,mini(223,recipe[1].length()*22),26,2,ink)
	svg += '<path fill="#%s" d="M80 299H147L160 293L173 299H240L173 302L160 308L147 302Z"/>' % color
	svg += _line(recipe[2],320,158,13,1,ink)
	svg += '<path fill="#%s" d="M160 337L164 348L178 349L167 356L171 369L160 361L149 369L153 356L142 349L156 348Z"/>' % color
	# Irregular streaks in the ink and small flecks of exposed pulp. Keep
	# them inside the die cut so the transparent corners stay transparent.
	var rng := RandomNumberGenerator.new()
	rng.seed = String(recipe[0]).hash()
	for stain in ["4d2c17","f7e8c0"]:
		var cuts := PackedStringArray()
		for i in 1250:
			var x := rng.randi_range(23,291)
			var y := rng.randi_range(73,303)
			var w := rng.randf_range(0.35,2.2) if i%11 else 0.32
			var h := rng.randf_range(0.45,1.5) if i%11 else rng.randf_range(1.9,14)
			cuts.append("M%d %dl%.1f 0l-.3 %.1fZ" % [x,y,w,h])
		svg += '<path fill="#%s" fill-opacity=".28" d="%s"/>' % [stain,"".join(cuts)]
	var img := Image.new()
	var err := img.load_svg_from_string(svg+"</svg>",1.5)
	assert(err == OK)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return img


func paper(kit: String, index: int) -> Material:
	var recipes: Array = CUTS.get(kit,CUTS.liquor_quart)
	var recipe: Array = recipes[posmod(index,recipes.size())]
	var name: String = recipe[0]
	if not cache.has(name):
		var mat := StandardMaterial3D.new()
		mat.resource_name = name
		mat.albedo_texture = ImageTexture.create_from_image(_draw(recipe))
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.48
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.88
		mat.metallic_specular = 0.13
		cache[name] = mat
	return cache[name]
