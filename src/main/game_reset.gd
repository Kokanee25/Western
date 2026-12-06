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
## missions set still holds, what this try set is gone.
static func retry(tree: SceneTree, what := "the mission's retry") -> void:
	CrashReports.begin_load(what)
	clear_for_retry()
	tree.reload_current_scene.call_deferred()


## A save loaded (#1148, SaveGame.load_slot): the world's statics cleared, the story as the save
## had it (its checkpoint too), the scene reloaded; ValleyWorld puts the rest of `d` on it.
static func load_save(tree: SceneTree, d: Dictionary) -> void:
	CrashReports.begin_load("the save's load")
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


## A retry: the world's statics cleared, the story put back to the mission's checkpoint.
static func clear_for_retry() -> void:
	clear_world()
	StoryState.restore(StoryState.checkpoint)


## The world's statics (not the story): what a fresh start, a retry and a load all clear.
static func clear_world() -> void:
	PropKit._made.clear()
	SceneHold.live.clear()  # (a scene's hold goes with its scene; none carried over a reload)
	PropLibrary._made.clear()
	Sight.clear_world()  # (each reload's world a new SightWorld: #1584)
	SightLight._lamps.clear()
	SightLight._lamps_frame = -1
	SightLight._cache.clear()
	Blood.clear()
	Blood._dry_owed = 0.0
	GunSmoke._clouds.clear()
	StructureMember._chips.clear()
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
