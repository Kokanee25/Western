extends Node
## The event bus. Systems announce what happened here and anything that cares listens, so fire,
## structures, bodies, sound, witnesses and memory can react to each other without knowing each
## other's internals. Keep signals small and explicit.

## Look input in degrees: x turns right, y pitches up. Sent by the mouse and touch screen; the player polls the stick itself.
signal look_input(delta_degrees: Vector2)
## The in-game clock entered a new hour (0-23).
signal hour_changed(hour: int)
## A new in-game day began. Day 1 is the first morning.
signal day_started(day: int)
## The debug time multiplier changed.
signal time_scale_changed(scale: float)
## A gun went off: where, which way, and who fired (for sound, witnesses, smoke...).
signal shot_fired(origin: Vector3, direction: Vector3, shooter: Node)
## A structure member broke (a pane shattered; in M3, boards and beams too).
signal member_broken(member_id: StringName)
## A stretch was torn out of a member (a charge holed a board, Structure.cut_member): `old` is gone
## and `pieces` (StructureMembers) are what's left of it either side, still in the frame.
signal member_cut(old: Node, pieces: Array)
## A bullet struck something. info: position, normal, direction, collider, member_id (if a building
## member), penetrated (bool), energy_before / energy_after (joules).
signal bullet_hit(info: Dictionary)
## A bullet went into a person. info: person (HumanBody), person_id, segment, hits
## ([{id, effect}]), position, direction, exit (world point or null), lodged (bool).
signal body_hit(info: Dictionary)
## A person went down (can't stand: shot in the leg, fainted, dead).
signal person_fell(person: Node, conscious: bool)
signal person_died(person: Node, cause: StringName)
## Someone shouted at the people around them ("Drop it!"). kind: &"drop_it" for now.
signal shouted(speaker: Node, kind: StringName)
## A bullet passed close by a person without hitting (the crack of a near miss): how close to
## his head, where it went by (nearest his head), how fast (m/s), and whether it's tumbling off a
## ricochet (it whizzes rather than snaps).
signal near_miss(person: Node, shooter: Node, distance: float, at: Vector3, speed: float, tumbling: bool)
## A ball took a man's hat off his head (the nearest near miss there is).
signal hat_shot(person: Node, shooter: Node, at: Vector3)
## Someone gave up: dropped their gun and put their hands up.
signal person_surrendered(person: Node)
## Someone who'd given up had his hands bound by `by`: under arrest, he goes where he's taken.
signal person_arrested(person: Node, by: Node)
## Someone said something out loud (shown as a subtitle to a player in earshot).
signal spoke(speaker: Node, text: String)
## Someone said something to another, not to the room (#1293, Overheard): two men talking. `info`:
## `clarity` 0..1 how well the player hears it (distance, walls), `to` the man spoken to (or null),
## `delivery` how it's said (angry, laughing, sly, low...: for the gestures), `exchange` and `line`
## (the town script's ids), `place`. His mouth moves as for `spoke`; the subtitle fades by `clarity`.
signal overheard(speaker: Node, text: String, info: Dictionary)
## Harlan heard a line (#2248): `key` (a town script line's id) by `speaker`, its words whole on his screen. Not one
## said out of earshot, with words lost in it, or that found no room there. Overheard keeps them (Speech's `heard`).
signal heard(speaker: Node, key: String)
## Someone's too close to a fire: `amount` is how badly it burnt them this moment.
signal scorched(person: Node, amount: float)
## A charge went off: where, and how big (kg TNT as it hits: one on the ground counts 1.8 times its
## own, Blast.effective_kg).
signal exploded(at: Vector3, kg: float)
## Lightning has struck `at` (`try weather`, #1825): `info` {event, hours, what ("roof", "tree", "ground"), id (the
## structure's), h, seen}. The fire's hook: nothing takes it up till fire's in the valley (#1129).
signal lightning_struck(at: Vector3, info: Dictionary)
## The ground over `area` (world xz) was dug or laid on (Ground.take/put): what stands or rests
## there looks again at what's under it.
signal ground_changed(area: Rect2)
## Digging reached something buried there (Ground.bury).
signal ground_uncovered(id: StringName, at: Vector3)
## A sound people might hear: where, how far it carries (m), what it was, and who made it.
signal noise(at: Vector3, loudness: float, kind: StringName, source: Node)
## Something someone did that others judge them by (Relations.WEIGHTS): drew, holstered, aimed at,
## shouted at, crowded, stared at, shot at, hit, killed, surrendered. `target` may be null.
signal deed(actor: Node, kind: StringName, target: Node, at: Vector3)
## A man shouting to his friends in a fight: kind (OutlawBrain.LINES "call_<kind>": &"reloading", &"hit",
## &"spotted", &"flank", &"covering", &"help", &"drag", &"down", &"dead", &"quit", &"fall_back",
## &"give_up"), who it's about (the man they're fighting, or a friend), and where (or Vector3.INF).
signal callout(speaker: Node, kind: StringName, about: Node, at: Vector3)
## Hours went by in a moment (the clock jumped: you were out cold, `why` &"out_cold"). Whatever
## runs on time catches up roughly: a fight is over, the gang's day is done, frights fade.
signal hours_passed(hours: float, why: StringName)
## A man gone from the world on his own account, not dead (#1125: the riders off after a black-out
## had gone with no word): `why` &"day_done" (his day had him ride out), &"rode_out" (walked out).
signal person_left(person: Node, why: StringName)
## Water thrown on a fire: where, how much (litres), and how many burning members it put out.
signal doused(at: Vector3, litres: float, put_out: int)
## A container broken (the prop kit's bottles and lamps, GlassProp): what it held let go on the floor
## at `at` (whiskey, lamp_oil, water), how much (litres) and what held it. The spills (the water lab's)
## take it up.
signal liquid_spilled(at: Vector3, liquid: StringName, litres: float, source: Node)


func _ready() -> void:
	DeedWatch.install(self)
