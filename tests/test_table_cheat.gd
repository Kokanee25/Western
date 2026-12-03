extends TestCase
## Your cheat at cards, the rules alone (#1483, TableCheat; data config/card_game.json `you_cheat`): a man
## sees it only through his own eyes (where he's looking, the light, how near, his eye and his drink, how
## well it's hidden, your drink), and answers it by who he is (temper, nerve, the stakes, his warmth to
## you, caught you before), up a ladder whose top, a hand on his gun, needs a hothead and a pot worth it.

var d: Dictionary


func before_each() -> void:
	d = (CardGame.data_file() as Dictionary).get("you_cheat", {}).duplicate(true)


func _c(deg := 10.0, lux := 30.0, dist := 1.2, eye := 0.6, his := 0.0, yours := 0.0, form := "bottom") -> float:
	return TableCheat.chance(d, form, deg, lux, dist, eye, his, yours)


func test_seen_only_by_eyes_on_your_hands_in_the_light() -> void:
	var base := _c()
	check(base > 0.0 and base < 1.0, "a sharp man watching a lit deal close may see it (%.2f)" % base)
	check_eq(_c(120.0), 0.0, "looking away: never")
	check(_c(60.0) < base, "at the edge of his eye: less (%.2f < %.2f)" % [_c(60.0), base])
	check_eq(_c(10.0, 0.1), 0.0, "in the dark: never")
	check(_c(10.0, 3.0) < base, "in poor light: less")
	check_eq(_c(10.0, 30.0, 12.0), 0.0, "past `far_m`: never")
	check(_c(10.0, 30.0, 5.0) < base, "across the room: less")
	check(_c(10.0, 30.0, 1.2, 0.6, 1.0) < base, "drink in him: less (%.2f)" % _c(10.0, 30.0, 1.2, 0.6, 1.0))
	check(_c(10.0, 30.0, 1.2, 0.6, 0.0, 1.0) > base, "drink in you: clumsier, more (%.2f)" % _c(10.0, 30.0, 1.2, 0.6, 0.0, 1.0))
	check(_c(10.0, 30.0, 1.2, 0.6, 0.0, 0.0, "palm") < base, "a palm hides better than a bottom deal")
	check(_c(10.0, 30.0, 1.2, 0.9) > _c(10.0, 30.0, 1.2, 0.3), "a sharper eye sees more")


func test_answered_by_who_he_is() -> void:
	var calm := TableCheat.rung(d, TableCheat.score(d, 0.1, 0.3, 2, 0.4, 0), 0.1, 2)
	var hot := TableCheat.rung(d, TableCheat.score(d, 1.0, 0.8, 14, -0.3, 1), 1.0, 14)
	check(calm <= TableCheat.ANSWERS.find(&"word"), "a mild man, small pot, warm to you: a look or a word (%s)" % TableCheat.ANSWERS[calm])
	check_eq(TableCheat.ANSWERS[hot], &"gun", "a hothead, a big pot, cold to you, caught you before: a hand on his gun")
	# Warmth softens it; the stakes harden it.
	var mid := TableCheat.score(d, 0.5, 0.5, 6, 0.0, 0)
	check(TableCheat.score(d, 0.5, 0.5, 6, 0.5, 0) < mid, "warm to you: softer")
	check(TableCheat.score(d, 0.5, 0.5, 14, 0.0, 0) > mid, "more in the pot: harder")
	check(TableCheat.score(d, 0.5, 0.5, 6, 0.0, 2) > mid, "caught you before: harder")
	# No killing over a hand unless his temper and the stakes take it there.
	check_eq(TableCheat.ANSWERS[TableCheat.rung(d, 2.0, 0.5, 14)], &"called", "not a hothead: called out, no gun")
	check_eq(TableCheat.ANSWERS[TableCheat.rung(d, 2.0, 1.0, 2)], &"called", "a hothead over a small pot: called out, no gun")
	# Every rung climbs in order.
	var last := -1
	for s in [0.0, 0.2, 0.35, 0.5, 0.6, 0.9]:
		var r := TableCheat.rung(d, s, 1.0, 20)
		check(r >= last, "the ladder climbs (%.2f: %s)" % [s, TableCheat.ANSWERS[r]])
		last = r
	check_eq(last, TableCheat.ANSWERS.size() - 1, "to the top")
