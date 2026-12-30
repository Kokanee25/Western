class_name QuickWord
extends RefCounted
## The quick word (#2038, Sean 2026-12-17: "a way to talk... very basic"): T (the pad's d-pad left, G's button,
## when there's trouble in reach) speaks one short line picked for the moment from five ("Leave it.", "Break it
## up.", "Easy.", "Get out.", "That's enough."; TownTrouble.options, config `happen.word.lines`). Where two fit,
## the first shows and a second tap within `swap_s` swaps it for the next; the shown line is said when the window
## closes (one that's the only fit, at once). No menu, no tree. Said, it's a deed to the nearest man in the
## happening (TownTrouble.word: his answer from his mind); with a gun out or your hands on him in the last
## `hands_s`, a threat.
## With no trouble in reach, T is a reply to the man you face, if something you've overheard opens one (#2248,
## TownReplies): "reply.<id>", said through the same gate with its `needs`.

var player: Player
## The town's side (tests set it; else the valley's folk's).
var trouble: TownTrouble
## The lines offered on the last tap, the one shown, and the swap window left (s).
var offered: Array = []
var shown := 0
var window := 0.0
## What the last word was and got: TownTrouble.word's {line, to, answer, how}, or {line} with nobody to hear.
var last := {}
## Words said, all told, and the last one's line (#1887: a scene hears your word, the hideout's stand-off).
var said_n := 0
var said_line := ""
## Your hands on a man: [man, the clock then].
var _hands: Array = []
var _clock := 0.0
var _text := ""


func _init(p: Player = null) -> void:
	player = p
	Events.deed.connect(_on_deed)


func _trouble() -> TownTrouble:
	if trouble != null:
		return trouble
	if player == null or not player.is_inside_tree():
		return null
	var vf := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	return vf.happen.trouble if vf != null and vf.happen != null else null


func _wd() -> Dictionary:
	var t := _trouble()
	return t._wd() if t != null else {}


## Trouble in reach of a word, or a reply open (the pad's d-pad left is the word's then, not G's).
func in_reach() -> bool:
	var t := _trouble()
	return t != null and (not t.near(player).is_empty() or not t.hp.replies.options(player).is_empty())


func text_of(line: String) -> String:
	if line.begins_with(TownReplies.KEY):
		return _trouble().hp.replies.text_of(line, player)
	var l: Dictionary = (_wd().get("lines", {}) as Dictionary).get(line, {})
	return String(l.get("text", "\"That's enough.\""))


## The key: the first tap offers the best line (said now if it's the only fit); a tap within the window swaps it.
func tap() -> void:
	if window > 0.0 and offered.size() > 1:
		shown = (shown + 1) % offered.size()
		_show(text_of(offered[shown]))
		window = float(_wd().get("swap_s", 0.8))
		return
	var t := _trouble()
	offered = scene_lines()
	if offered.is_empty() and t != null:
		offered = t.hp.replies.options(player)
		if offered.is_empty() and t.hp.replies.held() and t.near(player).is_empty():
			return  # (the reply on the screen can't be said this moment: nothing is, not some other word)
	if offered.is_empty():
		offered = t.options(player) if t != null else ["enough"]
	shown = 0
	_show(text_of(offered[0]))
	if offered.size() > 1:
		window = float(_wd().get("swap_s", 0.8))
	else:
		_say()


func step(delta: float) -> void:
	_clock += delta
	if window <= 0.0:
		return
	window -= delta
	if window <= 0.0:
		_say()


func _show(text: String) -> void:
	if player == null or player.wounds == null:
		return
	if _text != "":
		player.wounds.unsay(_text)
	_text = text
	player.wounds.say(text, float(_wd().get("show_s", 1.2)))


## A scene's own lines for the word (#1887: the hideout's stand-off offers "Easy." first): the first node of
## the group `word_lines` whose `word_lines(player)` isn't empty; else none.
func scene_lines() -> Array:
	if player == null or not player.is_inside_tree():
		return []
	for n: Node in player.get_tree().get_nodes_in_group(&"word_lines"):
		if n.has_method(&"word_lines"):
			var l: Variant = n.call(&"word_lines", player)
			if l is Array and not (l as Array).is_empty():
				return l
	return []


## The shown line said: the deed and his answer.
func _say() -> void:
	window = 0.0
	var line: String = offered[shown] if not offered.is_empty() else "enough"
	var t := _trouble()
	if line.begins_with(TownReplies.KEY) and t != null:
		if t.hp.replies.say(line, player, threatening()):
			said_n += 1
			said_line = line
		elif player != null and player.wounds != null:
			player.wounds.unsay(_text)  # (not true any more, or he's gone: it wasn't said)
		last = {"line": line}
		_text = ""
		return
	if player != null and player.wounds != null:
		Speech.say(player, _text if _text != "" else line, {"tier": Speech.Tier.PLAYER, "key": "player.word." + line, "silent": true})  # (the director's count of your word, #2089)
	said_n += 1
	said_line = line
	last = t.word(player, line, threatening()) if t != null else {}
	if last.is_empty():
		last = {"line": line}
	_text = ""


## A gun out, or your hands on the man in it just now.
func threatening() -> bool:
	if player != null and player.drink != null and player.drink.gun_out():
		return true
	var t := _trouble()
	if t == null or _hands.is_empty() or _clock - float(_hands[1]) > float(_wd().get("hands_s", 3.0)):
		return false
	var h := t.near(player)
	return not h.is_empty() and _hands[0] == t.folk.folk_man(t.man_of(h, player))


func _on_deed(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
	if actor == player and target != null and kind in [&"shove", &"kick", &"grab"]:
		_hands = [target, _clock]
