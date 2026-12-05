extends TestCase
## A hole Harlan shot in the saloon's wall, as news (#1495; TownNews `hole`, `found_hole`, `guess`, its wrong
## slots, its lines): no bodies. The valley's own (who sees it, the room's telling, the keeper, a save) is
## test_shot_hole.gd.
## - found, a man knows nothing but the hole; what he makes up is never Harlan, never the right night, and the
##   same each time he tells it;
## - told on, a slot goes wrong only among who fired, at whom and which night;
## - overnight a hole seen or found is kept and a told one fades;
## - every line it can come out as has its slots filled.

var news: TownNews


func before_each() -> void:
	StoryState.clear("news.")
	news = TownNews.new()
	news.town = [&"barkeep", &"rancher", &"miner", &"earl", &"cody", &"drifter"]


func after_each() -> void:
	StoryState.clear("news.")


func _hole(keeper := "barkeep") -> Dictionary:
	var r := news.hole(null, Vector3(1, 2, 3), Vector3.RIGHT, &"earl")
	r["keeper"] = keeper
	return r


func test_found_knows_nothing_and_what_he_makes_up_is_never_harlan_nor_the_night() -> void:
	var r := _hole()
	var rid := int(r.id)
	check(news.versions.is_empty(), "nobody saw it fired: nobody holds it")
	var v := news.found_hole(&"rancher", rid)
	check_eq(v.how, &"found", "he found it")
	check(v.who == &"" and v.whom == &"" and int(v.day) == TownNews.NO_DAY, "and knows nothing of who, at whom or when (%s)" % v)
	check(news.found_hole(&"rancher", rid).is_empty(), "found once")
	var who_from := ["cody", "harlan", "rancher", "drifter"]
	news.guess(&"rancher", rid, who_from, ["earl", "fiddler"], [2, 4])
	check(v.who != TownNews.HARLAN and v.who != &"" and v.who != &"rancher", "he puts it on another man (%s)" % v.who)
	check(int(v.day) <= int(r.day) - 2, "a night that isn't the right one (%d, it was %d)" % [v.day, r.day])
	check(String(v.wrong).contains("who"), "marked made up (%s)" % v.wrong)
	var first := news.line_of(&"rancher", rid, TownNews.HARLAN)
	news.versions = {}
	news.found_hole(&"rancher", rid)
	news.guess(&"rancher", rid, who_from, ["earl", "fiddler"], [2, 4])
	check_eq(news.line_of(&"rancher", rid, TownNews.HARLAN), first, "the same man tells the same tale")
	check(not first.contains("{") and first != "", "said whole (%s)" % first)


func test_told_on_only_who_whom_and_the_night_go_wrong() -> void:
	var r := _hole()
	var rid := int(r.id)
	var v := news._version(&"miner", r, &"saw")
	v["hole"] = true
	v["day"] = int(r.day)
	v.who = TownNews.HARLAN
	v.whom = &"earl"
	var wrong := 0
	for i in 90:
		var hearer := StringName("h%d" % i)
		check(news._told(&"miner", hearer, rid), "told %s" % hearer)
		var hv := news.version_of(hearer, rid)
		if String(hv.wrong) != "":
			wrong += 1
			check(String(hv.wrong) in ["who", "whom", "day"], "a hole's slot (%s)" % hv.wrong)
		check(not news.line_of(hearer, rid, TownNews.HARLAN).contains("{"), "said whole")
	check(wrong >= 15 and wrong <= 50, "one in three or so gone wrong (%d of 90)" % wrong)


func test_overnight_seen_and_found_are_kept_and_told_fades() -> void:
	var r := _hole()
	var rid := int(r.id)
	var v := news._version(&"miner", r, &"saw")
	v["hole"] = true
	news.found_hole(&"rancher", rid)
	news._told(&"miner", &"cody", rid)
	news.overnight()
	check(not news.version_of(&"miner", rid).is_empty(), "the man who saw it keeps it")
	check(not news.version_of(&"rancher", rid).is_empty(), "the man who found it keeps it (it's in the wall)")
	check(news.version_of(&"cody", rid).is_empty(), "a told hole fades")
	check(news.version_of(&"earl", rid).is_empty(), "small news: it doesn't reach the whole town")


func test_every_line_it_can_come_out_as() -> void:
	var r := _hole()
	var rid := int(r.id)
	var cases := [
		[&"miner", TownNews.HARLAN, &"earl", 0, "news.hole"], [&"miner", &"cody", &"earl", 1, "news.hole"],
		[&"miner", &"cody", &"", 3, "news.hole"], [&"miner", &"", &"", -1, "news.hole"],
		[&"barkeep", TownNews.HARLAN, &"", 1, "mine"], [&"barkeep", &"cody", &"earl", 2, "mine"], [&"barkeep", &"", &"", 1, "mine"]]
	for c: Array in cases:
		news.versions = {}
		var v := news._version(c[0], r, &"saw")
		v["hole"] = true
		v.who = c[1]
		v.whom = c[2]
		v["day"] = int(r.day) - int(c[3]) if int(c[3]) >= 0 else TownNews.NO_DAY
		var to_you := news.line_of(c[0], rid, TownNews.HARLAN)
		var to_him := news.line_of(c[0], rid, &"rancher")
		for l: String in [to_you, to_him]:
			check(l != "" and not l.contains("{"), "whole: %s" % l)
		if c[1] == TownNews.HARLAN:
			check(to_you.to_lower().contains("you"), "to your face, you (%s)" % to_you)
	check_eq(TownNews.night_of(4, 5), "last night", "the next evening's word")
	check_eq(TownNews.night_of(TownNews.NO_DAY, 5), "one night", "not known")
	check_eq(TownNews.night_of(-2, 2), "a few nights back", "a made-up night before the first day is still a night")
