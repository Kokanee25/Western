class_name OptionsPanel
extends CanvasLayer
## The options screen (C3b, #1443): Esc frees the mouse and opens it (Main); "Back to the game", a
## click beside it, or Esc again closes it. The comfort settings (Settings.COMFORT), a slider each from
## off to full: the volume, the view's kick at a shot, the head's bob as you move, and the held
## gun's wander as drawn. They change what you see and hear, never where the ball goes. Each change is
## saved as you drag (Settings.set_comfort). Below them the field of view (#1851): 55-90 degrees
## vertical, shown with the degrees across on this screen, 60 the standard (Settings.set_fov).

const WIDTH := 420.0
## Each setting's words: [label, what it does].
const ROWS := {
	&"master_volume": ["Volume", "Everything you hear."],
	&"view_kick": ["View kick", "How far the view jolts at a shot or a kick's contact. The ball goes where it would."],
	&"view_bob": ["View bob", "The head's bob, lean and dips as you move. The gun still rides your steps."],
	&"gun_sway": ["Gun sway shown", "How much the gun in your hand is drawn wandering. The ball still wanders: off, the sights can lie."],
}

var _root: Control
var _sliders := {}  # key -> HSlider
var _values := {}  # key -> Label
var _syncing := false
var _fov_slider: HSlider
var _fov_value: Label


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func is_open() -> bool:
	return _root.visible


func open() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.visible = true
	_set_player_input(false)
	_refresh()


func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	_set_player_input(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build() -> void:
	_root = Control.new()
	_root.name = "OptionsPanel"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	# A click beside the panel goes back to the game (it would have taken the mouse back anyway).
	_root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			close())
	add_child(_root)
	var bg := PanelContainer.new()
	bg.custom_minimum_size = Vector2(WIDTH, 0)
	bg.set_anchors_preset(Control.PRESET_CENTER)
	bg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bg.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.95)
	style.set_content_margin_all(12)
	bg.add_theme_stylebox_override(&"panel", style)
	_root.add_child(bg)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 8)
	bg.add_child(outer)
	var title := Label.new()
	title.text = "OPTIONS"
	outer.add_child(title)
	for key: StringName in Settings.COMFORT:
		var words: Array = ROWS[key]
		var row := HBoxContainer.new()
		outer.add_child(row)
		var label := Label.new()
		label.text = words[0]
		label.custom_minimum_size.x = 130
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_on_value.bind(key))
		row.add_child(slider)
		var value := Label.new()
		value.custom_minimum_size.x = 48
		row.add_child(value)
		var help := Label.new()
		help.text = words[1]
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		help.modulate = Color(1, 1, 1, 0.6)
		outer.add_child(help)
		_sliders[key] = slider
		_values[key] = value
	_build_fov(outer)
	# The test keys (Ctrl + a letter, the F keys): a debug build's always; a release build's only when
	# ticked here (#1873), so a player never sets one off.
	if not OS.is_debug_build():
		var tk := CheckBox.new()
		tk.name = "TestKeys"
		tk.text = "Test keys (Ctrl + a letter, F2-F11: for testing only)"
		tk.button_pressed = Controls.debug_keys
		tk.toggled.connect(func(on: bool) -> void: Controls.save_test_keys(on))
		outer.add_child(tk)
	_build_try(outer)
	var buttons := HBoxContainer.new()
	outer.add_child(buttons)
	var back := Button.new()
	back.text = "Back to the game"
	back.pressed.connect(close)
	buttons.add_child(back)
	var reset := Button.new()
	reset.text = "Comfort to full"
	reset.pressed.connect(func() -> void:
		for key: StringName in Settings.COMFORT:
			Settings.set_comfort(key, 1.0)
		_refresh())
	buttons.add_child(reset)


## The try-out switches (#2091, `Try`): ChatGPT's systems, each in the game's place while its box is
## ticked. All off unless Sean ticks one (or his build came with one on).
func _build_try(outer: Container) -> void:
	var head := Label.new()
	head.text = "Try (ChatGPT's work, in place of the game's own; off = the game as it is)"
	head.modulate = Color(1, 1, 1, 0.6)
	outer.add_child(head)
	var grid := GridContainer.new()
	grid.name = "Try"
	grid.columns = 2
	outer.add_child(grid)
	for k: StringName in Try.SWITCHES:
		var box := CheckBox.new()
		box.name = "Try_" + String(k)
		box.text = Try.SWITCHES[k]
		box.button_pressed = Try.on(k)
		box.toggled.connect(func(on: bool) -> void: Try.set_on(k, on))
		grid.add_child(box)


## The field of view's row: its own range and words (degrees, not a share).
func _build_fov(outer: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	outer.add_child(row)
	var label := Label.new()
	label.text = "Field of view"
	label.custom_minimum_size.x = 130
	row.add_child(label)
	_fov_slider = HSlider.new()
	_fov_slider.min_value = Settings.FOV_MIN
	_fov_slider.max_value = Settings.FOV_MAX
	_fov_slider.step = 1.0
	_fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fov_slider.value_changed.connect(_on_fov)
	row.add_child(_fov_slider)
	_fov_value = Label.new()
	_fov_value.custom_minimum_size.x = 120
	row.add_child(_fov_value)
	var help := Label.new()
	help.text = "Degrees up and down (across in brackets). Wider shows more but makes people look smaller and further off; %d is the standard." % roundi(Settings.FOV_DEFAULT)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.modulate = Color(1, 1, 1, 0.6)
	outer.add_child(help)


func _fov_words(v: float) -> String:
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var aspect := size.x / maxf(size.y, 1.0)
	return "%d° (%d° across)" % [roundi(v), roundi(Settings.fov_across(v, aspect))]


func _on_fov(v: float) -> void:
	_fov_value.text = _fov_words(v)
	if not _syncing:
		Settings.set_fov(v)


func _refresh() -> void:
	_syncing = true
	_fov_slider.value = Settings.fov
	_fov_value.text = _fov_words(Settings.fov)
	for key: StringName in _sliders:
		var v := float(Settings.get(key))
		(_sliders[key] as HSlider).value = v
		(_values[key] as Label).text = _words(v)
	_syncing = false


func _on_value(v: float, key: StringName) -> void:
	(_values[key] as Label).text = _words(v)
	if not _syncing:
		Settings.set_comfort(key, v)


static func _words(v: float) -> String:
	return "off" if v <= 0.001 else "%d%%" % roundi(v * 100.0)


func _set_player_input(on: bool) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = on
