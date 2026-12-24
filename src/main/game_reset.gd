class_name GameReset
## Backspace: the game back as it started, without quitting (Sean, 2026-10-23, issue #318): the
## main scene loaded again (the town rebuilt, the men back, the player at the spawn, the clock at
## its start), as Settings' look switches already do. What lives outside the scene and would make
## the second start differ from the first is put back first: the props' per-id counters (each
## prop's id, variant, glass and seed come from them) and SightLight's lamp list (it would read a
## freed lamp). The settings, the look in force and the caches of materials and sounds stay.
##
## The story (StoryState; review A5, #864): a reload is a fresh start and wipes it, so No Law's
## murder plays again after Backspace; a mission's retry (`retry`) puts back the story as it stood
## when that mission began. A save's load (`load_save`, #1148) is the retry's shape: the world's
## statics cleared (`clear_world`), then the saved story put back, never wiped.


## The overlay says so once the new scene is up.
static var just_reset := false
## The world as an act's retry should find it (`keep_for_retry`: a save's dictionary, its story the
## checkpoint), and the act it's for ({} / &"": a retry is a fresh valley with the story put back).
static var retry_world := {}
static var retry_world_for := &""


static func reset(tree: SceneTree) -> void:
	just_reset = true
	reload_scene(tree, "the game reset")


## Every reload of the running scene comes through here (Backspace, the gunfight lab's Y/X/Z, the
## look's I and M; issue #671): what lives outside the scene is put back first, and the freeze
## watchdog waits for the load (its first frames drawn end it), as at the start.
static func reload_scene(tree: SceneTree, what := "the scene's reload") -> void:
	CrashReports.begin_load(what)
	clear_statics()
	tree.reload_current_scene.call_deferred()


## A mission tried again (Enter after a lost try, or held): the game reloaded as `reload_scene`, but
## the story as it stood when the mission began (StoryState.checkpoint), not wiped: what earlier
## missions set still holds, what this try set is gone. Where the act kept its world for it
## (`keep_for_retry`, and the act being retried is that one: Missions.again_on_load), the retry is that
## world's load (#1530's playtest: after the hideout, Enter put the town back to day 1 and a save made
## then was 14 KB): the day, the hour, the town and you as you came in.
static func retry(tree: SceneTree, what := "the mission's retry") -> void:
	CrashReports.begin_load(what)
	prepare_retry()
	tree.reload_current_scene.call_deferred()


## A retry's statics, before its reload (the tests build the valley themselves): the kept world's
## load where there is one for the act retried, else the story put back. True if the world was kept.
static func prepare_retry() -> bool:
	if not retry_world.is_empty() and retry_world_for != &"" and retry_world_for == Missions.again_on_load:
		clear_for_load(retry_world.duplicate(true))
		return true
	clear_for_retry()
	return false


## The world now, kept for `act`'s retry (a save's capture, ~300 ms: called under a black card or fade).
## Its story is the checkpoint (what the retry puts back, as without it); the men the act made and
## brought along alive (Joe) aren't in it: the act makes them again.
static func keep_for_retry(tree: SceneTree, act: StringName) -> void:
	var d := SaveGame.capture(tree)
	var cp := StoryState.checkpoint
	d["story"] = {"facts": (cp.get("facts", {}) as Dictionary).duplicate(true),
			"when": (cp.get("when", {}) as Dictionary).duplicate(true), "checkpoint": cp.duplicate(true)}
	var people: Dictionary = d.get("people", {})
	for id: Variant in people.keys():
		var pd: Dictionary = people[id]
		if not pd.get("roster", false) and bool((pd.get("physiology", {}) as Dictionary).get("alive", true)):
			people.erase(id)
	retry_world = d
	retry_world_for = act


## A save loaded (#1148, SaveGame.load_slot): the world's statics cleared, the story as the save
## had it (its checkpoint too), the scene reloaded; ValleyWorld puts the rest of `d` on it.
static func load_save(tree: SceneTree, d: Dictionary) -> void:
	CrashReports.begin_load("the save's load")
	retry_world = {}  # (a retry after this is from the save's world on: its act keeps it again)
	retry_world_for = &""
	clear_for_load(d)
	tree.reload_current_scene.call_deferred()


## A load's statics: the world's cleared, the story and its checkpoint as the save had them, the
## save left for the next valley built (`SaveGame.pending`). (The tests build that valley themselves.)
static func clear_for_load(d: Dictionary) -> void:
	clear_world()
	var story: Dictionary = d.get("story", {})
	StoryState.restore(story)
	StoryState.checkpoint = (story.get("checkpoint", {}) as Dictionary).duplicate(true)
	SaveGame.pending = d


## A fresh start: everything static a new game would have empty, the story too.
static func clear_statics() -> void:
	clear_world()
	StoryState.wipe()
	Missions.again_on_load = &""  # (a new game retries nothing)
	SaveGame.last_load = {}  # (a new game loaded nothing: #1412)
	Cues.told_log.clear()  # (the cues told this game: a new one has told none, as its story's facts say: #1412)
	retry_world = {}
	retry_world_for = &""


## A retry: the world's statics cleared, the story put back to the mission's checkpoint.
static func clear_for_retry() -> void:
	clear_world()
	StoryState.restore(StoryState.checkpoint)


## The world's statics (not the story): what a fresh start, a retry and a load all clear.
static func clear_world() -> void:
	ShaderWarmup.covering = false  # (a warm-up cut off with its world: #1847's cue would wait on it)
	SaveGame.coming_in = false  # (a load cut off with its world: the notebook would wait on it, #1944)
	Notebook.now_hour = -1.0  # (the last world's clock, the notebook's `next_by`)
	PropKit._made.clear()
	MeshRecipe.forget_recent()  # (shared boards' meshes made again for the last world's members, #2209)
	SceneHold.live.clear()  # (a scene's hold goes with its scene; none carried over a reload)
	Speech.clear()  # (nobody mid-line, no scene's cast, no fact source of the last world: #2056)
	Doors.passable.clear()  # (the last world's leaves, #1883)
	PeopleGrid.clear()  # (the last world's men, freed, not handed to a look on the next one's first frame: #1412)
	PropLibrary._made.clear()
	Sight.clear_world()  # (each reload's world a new SightWorld: #1584)
	SightLight._lamps.clear()
	SightLight._lamps_frame = -1
	SightLight._cache.clear()
	SightLight.moon_share = -1.0  # (the last world's moon, #1832)
	SightLight.air_m = INF  # (the last world's weather, `try weather`: #1825)
	SightLight.flash_lux = 0.0
	Blood.clear()
	Blood._dry_owed = 0.0
	GunSmoke._clouds.clear()
	StructureMember._chips.clear()
	WoodChips.clear()  # (#1921: a kicked door's chips, pooled)
	GlassProp._shards.clear()
	# What men and props keep between them, by line, frame or building (review #1582 item 12, #1584):
	# a line said before the reset isn't still too fresh to say after it, no freed prop or building
	# is kept listening.
	KitProp._by_structure.clear()
	Structure._now_breaking.clear()
	CivilianBrain._said_at.clear()
	CivilianBrain._rough_spoke.clear()
	CivilianBrain._cower_at = -100000
	Reaction._claimed.clear()
	Reaction._claimed_low = 0
	Delivery._said.clear()
