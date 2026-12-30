class_name TownMoney
extends RefCounted
## What each of the town's people has on him, and who owes whom (#2206, payday: "money changes hands").
## Data `happen.money` (config/valley_folk.json): `pocket` cents a man starts with (`start` a person's own),
## `wages` what each paid man is handed at `pay_h` on a payday (Calendar's Saturdays and Payday Night),
## `debts` [{who, to, cents}] the cards' `owes` ties a man could pay out of his own pocket (the mine's
## account with the wagonwright isn't the shift boss's to pay: no entry, no paying); `drink_c` what a man
## at his drink (a `do: drink` block, in the world) hands the `house` every `drink_h` hours, while he has it.
##
## Money only moves by `move`: a debt paid (a quarrel over it settled by the deputy's "Pay the man.",
## TownTrouble.word), a pocket picked (TownHappenings.took; a jailed thief's take goes back), a drink
## paid for. Whole cents; nothing is made or lost but the wages. Kept in the save with the happenings.

var hp: TownHappenings
var d: Dictionary
## Person -> cents on him.
var cents := {}
## "debtor>creditor" -> cents owed.
var owed := {}
## "debtor>creditor" -> the town day it was paid off: they're quits (the cards' `owes` tie is no quarrel now).
var quits := {}
## The town day the wages were last paid.
var paid_day := -1
## What happened: [what (paid, moved, debt, drink, taken), who, to, cents] (the last `LOG_MAX`).
var log: Array = []
const LOG_MAX := 200
## The county's book, as the doctor keeps it (#2272): the cents turned in to him, or stopped out of a deputy's wage.
var county := 0
## The last drinks round paid for (day * 1000 + its count in the day).
var _round := -1


func _init(h: TownHappenings, data: Dictionary) -> void:
	hp = h
	d = data
	var start: Dictionary = d.get("start", {})
	for pid: String in start:
		if not pid.begins_with("_"):
			cents[StringName(pid)] = int(start[pid])
	for x: Dictionary in d.get("debts", []):
		owed[_key(StringName(String(x.who)), StringName(String(x.to)))] = int(x.cents)


static func _key(a: StringName, b: StringName) -> String:
	return "%s>%s" % [a, b]


## What `pid` has on him (a man never counted has the town's `pocket`).
func has(pid: StringName) -> int:
	return int(cents.get(pid, int(d.get("pocket", 50))))


## What `a` owes `b` (0: nothing he could pay himself).
func debt(a: StringName, b: StringName) -> int:
	return int(owed.get(_key(a, b), 0))


## Of two men, the one who owes the other out of his own pocket (&"" if neither).
func debtor_of(a: StringName, b: StringName) -> StringName:
	return a if debt(a, b) > 0 else (b if debt(b, a) > 0 else &"")


## Have these two settled what one owed the other?
func are_quits(a: StringName, b: StringName) -> bool:
	return quits.has(_key(a, b)) or quits.has(_key(b, a))


## His week's wages in cents (0: he draws none).
func wage(pid: StringName) -> int:
	return int((d.get("wages", {}) as Dictionary).get(String(pid), 0))


## Has he been paid today (a payday, past `pay_h`, and on the wages list)?
func paid_today(pid: StringName) -> bool:
	return paid_day == hp.folk.town_day() and (d.get("wages", {}) as Dictionary).has(String(pid))


## The payday's wages, once, at `pay_h` (TownHappenings.step; a clock set past it pays too).
func step() -> void:
	var day := hp.folk.town_day()
	_drinks(day)
	if paid_day == day or not Calendar.is_payday(day) or hp.folk.hour() < float(d.get("pay_h", 12.0)):
		return
	paid_day = day
	var wages: Dictionary = d.get("wages", {})
	for pid: String in wages:
		if not pid.begins_with("_"):
			cents[StringName(pid)] = has(StringName(pid)) + int(wages[pid])
			log.append(["paid", pid, "", int(wages[pid])])


## Every `drink_h` hours each man at his drink pays the house for it, while he has the price.
func _drinks(day: int) -> void:
	var every := float(d.get("drink_h", 0.5))
	var r := day * 1000 + int(hp.folk.hour() / maxf(every, 0.05))
	if r == _round:
		return
	var first := _round < 0
	_round = r
	if first:
		return  # (nothing's owed for the time before the game began)
	var house := StringName(String(d.get("house", "barkeep")))
	var price := int(d.get("drink_c", 15))
	for p: Dictionary in hp.folk.data.get("people", []):
		var pid := StringName(String(p.id))
		if pid == house or p.has("act") or hp.folk.state.get(pid) != &"in":
			continue
		if String(hp.folk.block_now(p, hp.folk.hour()).get("do", "")) == "drink" and has(pid) >= price:
			move(pid, house, price, "drink")


## `n` cents from `a` to `b`, as far as `a` has them: what moved.
func move(a: StringName, b: StringName, n: int, why := "moved") -> int:
	n = clampi(n, 0, has(a))
	if n <= 0:
		return 0
	cents[a] = has(a) - n
	cents[b] = has(b) + n
	log.append([why, String(a), String(b), n])
	if log.size() > LOG_MAX:
		log = log.slice(log.size() - LOG_MAX)
	return n


## Everything `pid` has on him, taken off him by Harlan at gunpoint (#2230): the cents (the purse's from here).
func taken(pid: StringName) -> int:
	var n := has(pid)
	cents[pid] = 0
	if n > 0:
		log.append(["taken", String(pid), "harlan", n])
	return n


## `n` cents out of Harlan's pocket into `pid`'s (his purse is PlayerPurse's: whoever calls has paid it out there).
func from_harlan(pid: StringName, n: int, why := "moved") -> void:
	if n <= 0:
		return
	cents[pid] = has(pid) + n
	log.append([why, "harlan", String(pid), n])


## `n` cents out of `pid`'s pocket into Harlan's (his purse is PlayerPurse's: whoever calls puts it in there).
func to_harlan(pid: StringName, n: int, why := "moved") -> void:
	if n <= 0:
		return
	cents[pid] = has(pid) - n
	log.append([why, String(pid), "harlan", n])


## A man from outside the town (TownStrangers) comes with `n` cents on him, and leaves it with what he has then.
func comes_with(pid: StringName, n: int) -> void:
	cents[pid] = maxi(n, 0)
	log.append(["came_with", String(pid), "", maxi(n, 0)])


func leaves(pid: StringName, why: String) -> int:
	if not cents.has(pid):
		return 0
	var n := int(cents[pid])
	cents.erase(pid)
	log.append([why, String(pid), "", n])
	return n


## `n` cents into the county's book, `whom` they were had from.
func county_in(n: int, whom: String) -> void:
	county += n
	log.append(["county", whom, "", n])


## `a` pays `b` what he owes him, as far as his pocket goes: what was paid (the debt's less by it).
func settle(a: StringName, b: StringName) -> int:
	var n := move(a, b, debt(a, b), "debt")
	if n > 0:
		var left := debt(a, b) - n
		if left > 0:
			owed[_key(a, b)] = left
		else:
			owed.erase(_key(a, b))
			quits[_key(a, b)] = hp.folk.town_day()
	return n


## What `a` owes `b` cut for (#2238, TownLastHour): `won`, he's clear of it and they're quits; else he owes twice it.
## The sum it was, or is now.
func cut(a: StringName, b: StringName, won: bool) -> int:
	var n := debt(a, b)
	if won:
		owed.erase(_key(a, b))
		quits[_key(a, b)] = hp.folk.town_day()
	else:
		n *= 2
		owed[_key(a, b)] = n
	log.append(["cut_clear" if won else "cut_double", String(a), String(b), n])
	return n


## "four dollars", "sixty cents", "two dollars and a half" (a line's {sum}).
static func words(n: int) -> String:
	const ONES := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
			"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	var say := func(k: int) -> String:
		if k < 20:
			return ONES[k]
		if k < 100:
			return TENS[k / 10] + ("-" + ONES[k % 10] if k % 10 else "")
		return str(k)
	var dollars := n / 100
	var c := n % 100
	if dollars == 0:
		return "%s cent%s" % [say.call(c), "" if c == 1 else "s"]
	var out := "%s dollar%s" % [say.call(dollars), "" if dollars == 1 else "s"]
	if c == 50:
		return out + " and a half"
	return out if c == 0 else "%s and %s cents" % [out, say.call(c)]


func to_dict() -> Dictionary:
	var c := {}
	for pid: StringName in cents:
		c[String(pid)] = int(cents[pid])
	return {"cents": c, "owed": owed.duplicate(), "quits": quits.duplicate(), "paid_day": paid_day, "county": county}


func from_dict(s: Dictionary) -> void:
	if s.is_empty():
		return
	cents.clear()
	for pid: String in s.get("cents", {}):
		cents[StringName(pid)] = int(s.cents[pid])
	owed = (s.get("owed", {}) as Dictionary).duplicate()
	for k: String in owed:
		owed[k] = int(owed[k])
	quits = (s.get("quits", {}) as Dictionary).duplicate()
	paid_day = int(s.get("paid_day", -1))
	county = int(s.get("county", 0))
