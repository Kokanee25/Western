extends TestCase
## ScreenText (src/debug/screen_text.gd, #1853): only what a player can read on screen, when each line
## came up and how long it stayed, and what drew over it.

var root: Node
var layer: CanvasLayer
var st: ScreenText
var _size: Vector2i


func before_each() -> void:
	# Headless, the window is a few pixels: the player's 960x540 for these.
	_size = get_tree().root.size
	get_tree().root.size = Vector2i(960, 540)
	root = Node.new()
	add_child(root)
	layer = CanvasLayer.new()
	root.add_child(layer)
	st = ScreenText.new()
	root.add_child(st)
	await process_frames(1)


func after_each() -> void:
	get_tree().paused = false
	get_tree().root.size = _size
	root.queue_free()
	await process_frames(1)


func _label(text: String, top := 400.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(100, top)
	l.size = Vector2(600, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(l)
	return l


func _texts() -> Array:
	return st.report().text.map(func(e: Dictionary) -> String: return e.text)


func test_only_text_a_player_can_see_is_read() -> void:
	_label("Dawn. A shot, a while back.")
	var hidden := _label("hidden", 100)
	hidden.visible = false
	var clear := _label("see-through", 150)
	clear.modulate.a = 0.0
	_label("   ", 200)
	var off := _label("off the screen", -500)
	off.position = Vector2(-5000, -5000)
	var other := CanvasLayer.new()
	other.visible = false
	root.add_child(other)
	var under := Label.new()
	under.text = "on a hidden layer"
	other.add_child(under)
	st.step(0.1)
	check_eq(_texts(), ["Dawn. A shot, a while back."], "only the visible line is read")
	var line: Dictionary = st.report().text[0]
	check(line.at in ["top", "middle", "bottom"], "it says where on the screen: %s" % line.at)
	check(int(line.rect[2]) < 600, "its rect is the words', not the label's box: %s" % [line.rect])


func test_a_line_gone_is_logged_with_how_long_it_stayed() -> void:
	var l := _label("Hold it! Who's that?")
	for i in 6:
		st.clock += 0.1
		st.step(0.1)
	var now: Dictionary = st.report().text[0]
	check_near(float(now.up_s), 0.5, 0.11, "up for about half a second so far")
	l.text = ""
	st.clock += 0.1
	st.step(0.1)
	check(st.report().text.is_empty(), "nothing on screen now")
	var gone: Dictionary = st.report().log[-1]
	check_eq(gone.text, "Hold it! Who's that?", "the log has it")
	check_near(float(gone.up_s), 0.6, 0.11, "with how long it stayed")
	check(gone.short, "four words in 0.6 s is too quick to read")


func test_new_words_on_the_same_label_are_a_new_line() -> void:
	var l := _label("Harlan. You're Harlan.")
	for i in 30:
		st.clock += 0.1
		st.step(0.1)
	l.text = "Nod to help him, shake to leave."
	st.clock += 0.1
	st.step(0.1)
	check_eq(_texts(), ["Nod to help him, shake to leave."], "the new words are up")
	var gone: Dictionary = st.report().log[-1]
	check_eq(gone.text, "Harlan. You're Harlan.", "the old words are logged")
	check(not gone.short, "three seconds is long enough for three words")


func test_a_prompt_over_a_line_is_said() -> void:
	_label("You going to help me or not?", 400)
	_label("Hold E on his wound to press it", 400)
	for i in 5:
		st.clock += 0.1
		st.step(0.1)
	var lines: Array = st.report().text
	check_eq(lines.size(), 2, "both are up")
	check(float((lines[0].overlapped as Dictionary).get(lines[1].text, 0.0)) > 0.3, "each says the other overlapped it: %s" % [lines[0]])


func test_the_debug_tools_text_isnt_the_screen() -> void:
	var tool := ScreenText.new()  # any node whose script is under src/debug/
	layer.add_child(tool)
	var l := Label.new()
	l.text = "FPS 60"
	l.size = Vector2(100, 30)
	tool.add_child(l)
	_label("Packed and bound.")
	st.step(0.1)
	check_eq(_texts(), ["Packed and bound."], "the overlay's line is left out")


func test_its_clock_stops_while_paused() -> void:
	await physics_frames(2)
	var t0 := st.clock
	get_tree().paused = true
	await physics_frames(5)
	check_near(st.clock, t0, 0.001, "no screen time passes paused")
	get_tree().paused = false
	await physics_frames(5)
	check(st.clock > t0, "and runs again after")


## #1873: the bottom lines are one label. A line joining it (or leaving it) doesn't log the others as
## gone: each line's own time up, so a "short" is a line that really went too soon.
func test_one_label_s_lines_each_their_own() -> void:
	var l := _label("First line here.")
	st.step(1.0)
	st.clock += 1.0
	l.text = "First line here.\nSecond line now."
	st.step(1.0)
	st.clock += 2.0
	l.text = "Second line now."
	st.step(1.0)
	var gone := st.gone.map(func(e: Dictionary) -> String: return "%s %.1f" % [e.text, e.up_s])
	check_eq(gone, ["First line here. 3.0"], "only the first line went, after its whole 3 s")
	check(_texts().has("Second line now."), "the second still up")
	check(st.report().text.all(func(e: Dictionary) -> bool: return (e.overlapped as Dictionary).is_empty()), "a label's lines don't overlap each other")
