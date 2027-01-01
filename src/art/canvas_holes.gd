class_name CanvasHoles
extends RefCounted
## The balls' holes in a cloth (#2312): every one of them, where it is in the weave (metres along and down the
## cloth) and how wide. The shader reads them from a small table of cells CELL across, SLOTS holes a cell
## (awning_canvas.gdshader `holes`), so a shot writes a few texels and a pixel looks at one cell. None heals: where a
## cell's full the two nearest in it have torn into one.

const CELL := 0.12
const SLOTS := 8
## How far past its edge a hole shows (m: its frayed threads, the smear the ball wiped off on it, the pucker round it).
const FRAY := 0.02

## [x, y, r] each, in the order they were made.
var list := PackedVector3Array()
var texture: ImageTexture
var cells := Vector2i.ONE

var _image: Image
var _in_cell := {}  # cell -> PackedVector3Array (at most SLOTS)
var _dirty := false


func _init(size: Vector2) -> void:
	cells = Vector2i(ceili(size.x / CELL), ceili(size.y / CELL))
	# (made with the cloth, 20 kB: the first ball only writes to it)
	_image = Image.create_empty(cells.x * SLOTS, cells.y, false, Image.FORMAT_RGBAH)
	texture = ImageTexture.create_from_image(_image)


func add(at: Vector2, r: float) -> void:
	list.append(Vector3(at.x, at.y, r))
	var reach := r + FRAY
	var lo := Vector2i(((at - Vector2.ONE * reach) / CELL).floor()).clampi(0, 1 << 20)
	var hi := Vector2i(((at + Vector2.ONE * reach) / CELL).floor()).min(cells - Vector2i.ONE)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			_put(Vector2i(x, y), Vector3(at.x, at.y, r))
	_dirty = true


func _put(c: Vector2i, h: Vector3) -> void:
	var here: PackedVector3Array = _in_cell.get(c, PackedVector3Array())
	here.append(h)
	if here.size() > SLOTS:
		_join(here)
	_in_cell[c] = here
	for k in here.size():
		# (from the cell's corner: a half float holds a tenth of a millimetre over 12 cm)
		_image.set_pixel(c.x * SLOTS + k, c.y, Color(here[k].x - c.x * CELL, here[k].y - c.y * CELL, here[k].z, 1.0))


## The two nearest torn into one that covers both.
static func _join(here: PackedVector3Array) -> void:
	var best := INF
	var pair := Vector2i(0, 1)
	for i in here.size():
		for j in range(i + 1, here.size()):
			var d := Vector2(here[i].x - here[j].x, here[i].y - here[j].y).length() + here[i].z + here[j].z
			if d < best:
				best = d
				pair = Vector2i(i, j)
	var a := here[pair.x]
	var b := here[pair.y]
	var pa := Vector2(a.x, a.y)
	var pb := Vector2(b.x, b.y)
	var apart := pa.distance_to(pb)
	var r := maxf((apart + a.z + b.z) * 0.5, maxf(a.z, b.z))
	var mid := pa if apart < 1e-5 else pa + (pb - pa) / apart * clampf(r - a.z, 0.0, apart)
	here[pair.x] = Vector3(mid.x, mid.y, r)
	here.remove_at(pair.y)


## Is the cloth gone there?
func open_at(at: Vector2) -> bool:
	for h: Vector3 in _in_cell.get(Vector2i((at / CELL).floor()), PackedVector3Array()):
		if Vector2(h.x, h.y).distance_squared_to(at) < h.z * h.z:
			return true
	return false


## The table to the card, once a frame at most however many went through. True if it was sent.
func send() -> bool:
	if not _dirty:
		return false
	_dirty = false
	texture.update(_image)
	return true
