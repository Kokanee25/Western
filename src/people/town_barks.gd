class_name TownBarks
extends RefCounted
## The town's barks (townsfolk step 9, #1152; docs/briefs/townsfolk.md §5 "What they say"): the line
## picker over the town's script (TownScript, `config/town_script.json`). A line is picked only if the
## script gives it an `if` (its `when` as data); `on` says which moment asks for it:
##   `pass` (Harlan within the folk's talk reach, ValleyFolk._talk_step), `chat` and `chat.reply` (two
##   men by each other, in your hearing, ValleyFolk._chat_step: one says, the other answers), `knock`
##   and `knock.wait` (a shopkeeper at his door, and again if you stand there), `react.<x>` (Reaction's
##   stages: shot_far, flee, ring, doc, gun, back; `react.shove`, a shove seen, CivilianBrain._saw_shove), `undertaker` (at a body, ValleyFolk._dead_step),
##   `room.<x>` (the saloon's bits, SaloonRoom by ValleyFolk.room_line: toast, hail, leave, answer, glass; heckle,
##   not_funny: the room's answers to the first night's bit, SaloonRoom.answer_joke, #810).
## The rest of `if`, all of which must hold (each counts toward how specific the line is):
##   `regard` the speaker's own band (TownRegard) or a list; `view` his own view of Harlan
##   (TownNews.view_of_harlan, "*" any: he holds news of him); `fact` StoryState facts
##   (ValleyFolk.story_holds' shape, each key counts); `day` the day kind; `hour` [from, to) (to past
##   24 runs over midnight); `spot` what he's doing there (his block's `do`); `at` a tag of where he
##   is (`saloon`, `store`, his block's place or spot); `whom` his version has the man down's name
##   (true) or not (false); `who_you` his version has Harlan firing; `shaken`; `indoors` (true or false:
##   under a roof, #1272: "Get in and shut it" from a woman already in the saloon); `opinion` {name: at
##   least}; `once` "ever" (said once in the game, not once a day); `you` tags of Harlan's that must
##   all be in ctx `you` ("!x": must not be; TownDrunk.you_tags, #1312: what the drunk sees on him and
##   the town knows he did today), each counting 3; `saw` the same of the moment a silence's line answers
##   (`on` "silence.<kind>", TownSilences.tags, #2233); `sober` (true or false: the drunk's own, #1312);
##   `not_who` (ids it can't be true of);
##   `law` what the law verb was done to (TownLaw, #1433: `shooter` a man the town holds shot somebody,
##   `man` anyone else), a value or a list; `laid_out` [from, to] town days since Harlan was put on the floor by
##   fists, as his own version has it (0 today; #2231), `laid_you_out` the same, for the man who did it.
## The rules: the most specific line that fits wins (`specificity`, his own pool's one more; then a
## line of his own pool before a shared one); a person says a given line once a day; nobody says a line another said in
## the last `same_line_s`; nobody hears the same words twice in a town day (`heard`, #1426: the wording
## gives way to the next, else the line to another); the speaker must hold the news (view, whom, who_you are his own
## version's). One bark per group as Harlan passes is ValleyFolk's (`blocked`, `block`), by place.
## The wording by the speaker's seed (TownScript.pick).

## Defaults; ValleyFolk's data `barks` may set them.
var same_line_s := 60.0
var group_m := 4.0
var group_clear_m := 10.0
## A group you stand by speaks again after this long (s; #1184: one line, then a group you stood
## beside for minutes kept quiet till you'd walked 10 m off and back).
var group_again_s := 45.0

## pid -> {line id: the town day he last said it}; and those said once for good.
var said := {}
var said_ever := {}
## line id -> when anyone last said it (the folk's seconds).
var last_said := {}
## Where a group was barked at as Harlan passed: [Vector3], cleared once he's off; and when (the
## folk's seconds, -1 for good till he's off).
var blocks: Array[Vector3] = []
var block_t: Array[float] = []
## Who barked at each block (#1325: a man who barked walking by, then sat with another, let her bark too):
## a block holds round where he stands now as well as where he spoke.
var block_by: Array = []
## What was said: [pid, line id, text, on, when].
var log: Array = []
## What each man has heard today, Harlan included (#1426, the hearer's side: nobody hears the same words
## twice in a town day): {"day": the town day, "by": {pid: {key: true}}}; a key is a line's id and words
## (`key_of`: another wording of it is other words) or a news record's (`news_key`). A new day forgets.
var heard := {"day": -1, "by": {}}
## Who'd hear `pid` speak now: (pid: String) -> Array of ids, Harlan's `harlan` (the folk's
## FolkDayBook.hearers_of; a lab's stand-in world its own). Unset, or ctx `hearers` given, that wins.
var hearers_of := Callable()


func _init(dials: Dictionary = {}) -> void:
	same_line_s = float(dials.get("same_line_s", same_line_s))
	group_m = float(dials.get("group_m", group_m))
	group_clear_m = float(dials.get("group_clear_m", group_clear_m))
	group_again_s = float(dials.get("group_again_s", group_again_s))


## The lines `on` asks for that fit `ctx`, most specific first: [line id].
## ctx: pid, pools (his first), band, view, hour, day_kind, at (tags), spot, whom, who_you, shaken,
## opinion. A key the caller leaves out fails any line that asks about it.
static func fitting(on: String, ctx: Dictionary) -> Array:
	var found: Array = []
	var pools: Array = ctx.get("pools", [])
	var meta := TownScript.meta()
	for id: String in meta:
		var m: Dictionary = meta[id]
		var c: Dictionary = m.get("if", {})
		if c.is_empty() or String(c.get("on", "")) != on:
			continue
		var pool_at := pools.find(String(m.speaker))
		if pool_at < 0:
			continue
		if not holds(c, ctx):
			continue
		if bool(ctx.get("grim", false)) and idle(on, c):
			continue  # (a man shot near him a little while since: no "dead town" talk over the body, #1529)
		# His own pool's lines (a man with a trade's: the smith's, not the town's) count one more
		# (#1184: the town's shared "Morning." and weather came from three men in ten minutes, over their own).
		var own := 1 if pool_at == 0 and pools.size() > 1 else 0
		found.append([-(specificity(c) + own), pool_at, id])
	found.sort()
	return found.map(func(x: Array) -> String: return String(x[2]))


## The talk a death nearby hushes (#1529, ctx `grim`): a passing or chatting line whose `if` asks nothing
## of the news, the story or his nerves (`IDLE_ON`; none of `NEWS_KEYS`).
const IDLE_ON := ["pass", "chat", "chat.reply"]
const NEWS_KEYS := ["view", "whom", "who_you", "fact", "shaken", "law", "laid_out", "laid_you_out"]


static func idle(on: String, c: Dictionary) -> bool:
	if not on in IDLE_ON:
		return false
	for k: String in NEWS_KEYS:
		if c.has(k):
			return false
	return true


## How specific a line's `if` is, not counting `on`: what he holds himself of the news counts
## most (`view` 4, `whom` and `who_you` 3 each), a story fact 2 each, anything else 1 (so a man's own
## news of Harlan comes before the badge's word, and that before the hour's greeting; `once` 1).
const WEIGHT := {"view": 4, "whom": 3, "who_you": 3, "laid_out": 4, "laid_you_out": 6}


static func specificity(c: Dictionary) -> int:
	var n := 0
	for k: String in c:
		if k == "on" or k == "not_who":
			continue
		if k == "once":
			n += 1  # a moment once for good (the badge first seen) before the day's ordinary line
		elif k == "fact":
			n += 2 * (c[k] as Dictionary).size()
		elif k == "opinion":
			n += (c[k] as Dictionary).size()
		elif k == "you" or k == "saw":
			for t: Variant in (c[k] if c[k] is Array else [c[k]]):
				n += 0 if String(t).begins_with("!") else 3  # what he sees on you, over the story's facts (2 each)
		else:
			n += int(WEIGHT.get(k, 1))
	return n


## Does `ctx` meet every condition of `c`?
static func holds(c: Dictionary, ctx: Dictionary) -> bool:
	for k: String in c:
		var want: Variant = c[k]
		match k:
			"on", "once":
				pass
			"regard":
				if not _is_in(String(ctx.get("band", "")), want):
					return false
			"view":
				var v := String(ctx.get("view", ""))
				if v == "" or (String(want) != "*" and v != String(want)):
					return false  # he must hold news of Harlan himself
			"fact":
				if not ValleyFolk.story_holds(want):
					return false
			"day":  # (a kind that's also another counts as it: Payday Night is a payday)
				if not _day_is(String(ctx.get("day_kind", "")), want):
					return false
			"hour":
				if not ctx.has("hour") or not in_hours(float(ctx.hour), float(want[0]), float(want[1])):
					return false
			"spot":
				if not _is_in(String(ctx.get("spot", "")), want):
					return false
			"law":
				if not _is_in(String(ctx.get("law", "")), want):
					return false
			"at":
				var tags: Array = ctx.get("at", [])
				var any := false
				for w: Variant in (want if want is Array else [want]):
					any = any or tags.has(String(w))
				if not any:
					return false
			"you", "saw":
				var tags: Array = ctx.get(k, [])
				for w: Variant in (want if want is Array else [want]):
					var t := String(w)
					if t.begins_with("!"):
						if tags.has(t.substr(1)):
							return false
					elif not tags.has(t):
						return false
			"laid_out", "laid_you_out":
				var n := int(ctx.get(k, -1))
				if n < int(want[0]) or n > int(want[1]):
					return false
			"not_who":  # (a man it can't be true of: the doctor pinned the badge on, he's not seeing it for the first time)
				if (want as Array).has(String(ctx.get("pid", ""))):
					return false
			"whom", "who_you", "shaken", "indoors", "sober":
				if not ctx.has(k) or bool(ctx[k]) != bool(want):
					return false
			"opinion":
				var o: Dictionary = ctx.get("opinion", {})
				for n: String in want:
					if float(o.get(n, -INF)) < float(want[n]):
						return false
			_:
				return false  # a condition this picker doesn't know: never guess
	return true


static func _day_is(have: String, want: Variant) -> bool:
	for w: Variant in (want as Array if want is Array else [want]):
		if have != "" and FolkDayBook.kind_is(have, String(w)):
			return true
	return false


static func _is_in(have: String, want: Variant) -> bool:
	if have == "":
		return false
	if want is Array:
		return (want as Array).has(have)
	return have == String(want)


## Is `h` in [from, to)? `to` past 24 runs over midnight (20 to 26: eight in the evening to two).
static func in_hours(h: float, from: float, to: float) -> bool:
	return (h >= from and h < to) or (to > 24.0 and h + 24.0 >= from and h + 24.0 < to)


## May `pid` say `id` now (`day` the town's day, `now` the folk's seconds)?
func allowed(pid: String, id: String, day: int, now: float) -> bool:
	if int((said.get(pid, {}) as Dictionary).get(id, -1)) == day:
		return false  # once a day a person
	if (said_ever.get(pid, {}) as Dictionary).has(id):
		return false
	if last_said.has(id) and now - float(last_said[id]) < same_line_s:
		return false  # another said it within the minute
	return true


## The line for `on` that fits `ctx` and the limits allow, said: [id, text] (the wording by his seed,
## the next one on if a hearer's heard that today, `slots` filled), or [] if none. Counts it as said,
## and as heard by those who'd hear him (ctx `hearers`, else `hearers_of`).
func pick(on: String, ctx: Dictionary, day: int, now: float, slots: Dictionary = {}) -> Array:
	var pid := String(ctx.get("pid", ""))
	var who: Array = ctx["hearers"] if ctx.has("hearers") else hearers(pid)
	for id: String in fitting(on, ctx):
		if not allowed(pid, id, day, now):
			continue
		var text := words_for(id, TownScript.seed_of(pid, id), who, day, slots)
		if text == "":
			continue
		mark(pid, id, day, now)
		hear(who, key_of(id, text), day)
		log.append([pid, id, text, on, now])
		return [id, text]
	return []


# --- The hearer's side (#1426) ---------------------------------------------------------------------

## A line said straight from the script, not picked (a manners line, the barkeep's order): its words by
## `seed` none of those who'd hear `pid` has heard today (`words_for`), counted as heard by them; "" if
## they've heard them all, unless `must` (a word said every time it's so: the order taken), then the
## seed's own.
func words_said(pid: String, id: String, seed: int, day: int, slots: Dictionary = {}, must := false) -> String:
	var who := hearers(pid)
	var text := words_for(id, seed, who, day, slots)
	if text == "" and must:
		text = TownScript.pick([id], seed, slots)
	if text != "":
		hear(who, key_of(id, text), day)
	return text


## The key of a line's words: its id and its text (two wordings of one line are other words).
static func key_of(id: String, text: String) -> String:
	return "%s#%d" % [id, text.hash()]


static func news_key(rid: int) -> String:
	return "news:%d" % rid


## May the news `rid`, worded `text`, be told in `who`'s hearing: none has heard the item today, nor
## those words of another (two records' news can read the same: "Two shots, by the saloon.").
func news_fresh(who: Array, rid: int, text: String, day: int) -> bool:
	return not any_heard(who, news_key(rid), day) and (text == "" or not any_heard(who, key_of("news", text), day))


func hear_news(who: Array, rid: int, text: String, day: int) -> void:
	hear(who, news_key(rid), day)
	if text != "":
		hear(who, key_of("news", text), day)


## Those who'd hear `pid` speak now (`hearers_of`), him left out.
func hearers(pid: String) -> Array:
	if not hearers_of.is_valid():
		return []
	var out: Array = []
	for h: Variant in hearers_of.call(pid):
		if String(h) != pid:
			out.append(String(h))
	return out


func _today(day: int) -> Dictionary:
	if int(heard.day) != day:
		heard = {"day": day, "by": {}}
	return heard.by


## Has any of `who` heard `key` today?
func any_heard(who: Array, key: String, day: int) -> bool:
	var by := _today(day)
	for h: Variant in who:
		if (by.get(String(h), {}) as Dictionary).has(key):
			return true
	return false


## `who` have heard `key` today.
func hear(who: Array, key: String, day: int) -> void:
	var by := _today(day)
	for h: Variant in who:
		var k := String(h)
		if not by.has(k):
			by[k] = {}
		by[k][key] = true


## `id`'s words by `seed` (TownScript.pick, `slots` and `facts` as its) that none of `who` has heard today:
## the seed's wording, else the next on round its wordings; "" if they've heard them all.
func words_for(id: String, seed: int, who: Array, day: int, slots: Dictionary = {}, facts: Array = []) -> String:
	var n := maxi(1, TownScript.words(id).size())
	for k in n:
		var text := TownScript.pick([id], seed + k, slots, facts)
		if text == "":
			return ""
		if who.is_empty() or not any_heard(who, key_of(id, text), day):
			return text
	return ""


## Count `id` as said by `pid` (a line said another way still keeps the limits).
func mark(pid: String, id: String, day: int, now: float) -> void:
	if not said.has(pid):
		said[pid] = {}
	said[pid][id] = day
	var c: Dictionary = (TownScript.meta().get(id, {}) as Dictionary).get("if", {})
	if String(c.get("once", "")) == "ever":
		if not said_ever.has(pid):
			said_ever[pid] = {}
		said_ever[pid][id] = true
	last_said[id] = now


## Has `pid` said `id` today (any line he's been counted for)?
func said_today(pid: String, id: String, day: int) -> bool:
	return int((said.get(pid, {}) as Dictionary).get(id, -1)) == day


## One bark at Harlan a group as he passes: a man within `group_m` of a group already barked at.
## `now` (the folk's seconds) given: a block older than `group_again_s` has lapsed.
func blocked(at: Vector3, now := -1.0, but: Node3D = null) -> bool:
	for i in blocks.size():
		var b := blocks[i]
		if but != null and i < block_by.size() and is_instance_valid(block_by[i]) and block_by[i] == but:
			continue  # (`but`: his own block doesn't hold him: his set's next line, #1325)
		if now >= 0.0 and block_t[i] >= 0.0 and now - block_t[i] > group_again_s:
			continue
		if Vector2(b.x - at.x, b.z - at.z).length() < group_m:
			return true
		var by: Variant = block_by[i] if i < block_by.size() else null
		if by != null and is_instance_valid(by) and by is Node3D:
			var n := (by as Node3D).global_position
			if Vector2(n.x - at.x, n.z - at.z).length() < group_m:
				return true
	return false


func block(at: Vector3, now := -1.0, by: Node3D = null) -> void:
	blocks.append(at)
	block_t.append(now)
	block_by.append(by)


## Harlan's moved on: the groups he's left behind may greet him again next time.
## (`now` given: a block younger than CLEAR_AFTER_S stays, #1325: off 40 m and straight back, the group you'd
## just passed greeted you again 2.6 s on.)
const CLEAR_AFTER_S := 8.0
func clear_far(harlan: Vector3, now := -1.0) -> void:
	var keep: Array[Vector3] = []
	var keep_t: Array[float] = []
	var keep_by: Array = []
	for i in blocks.size():
		var b := blocks[i]
		if Vector2(b.x - harlan.x, b.z - harlan.z).length() < group_clear_m \
				or (now >= 0.0 and block_t[i] >= 0.0 and now - block_t[i] < CLEAR_AFTER_S):
			keep.append(b)
			keep_t.append(block_t[i])
			keep_by.append(block_by[i] if i < block_by.size() else null)
	blocks = keep
	block_t = keep_t
	block_by = keep_by


func to_dict() -> Dictionary:
	return {"said": said.duplicate(true), "said_ever": said_ever.duplicate(true), "heard": heard.duplicate(true),
			"last_said": last_said.duplicate()}


func from_dict(d: Dictionary) -> void:
	said = (d.get("said", {}) as Dictionary).duplicate(true)
	said_ever = (d.get("said_ever", {}) as Dictionary).duplicate(true)
	last_said = (d.get("last_said", {}) as Dictionary).duplicate()  # a line said a minute ago (#1430; on the folk's _ran)
	var h: Dictionary = d.get("heard", {})
	heard = {"day": int(h.get("day", -1)), "by": (h.get("by", {}) as Dictionary).duplicate(true)}
