# Salt Creek Hotel · Four minutes fast · silver pocket watch

0.1774 × 0.0864 × 0.0290 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 2,868 | 13 | 3 × 1024² |

One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `tuttle_watch` with `pbr:tuttle_watch`. Rest at XII for the clock driver. Hour and Minute turn clockwise around local +Z using negative angles. Display the town cycle plus four minutes. The watch is displayed open. Keep both cover and engraving together if animating the lid. The inner dedication matches Orrin Tuttle’s depot mug, slot 6. The chain is a posed accessory. For table placement rotate the assembly −90° about X and raise it by its back depth. Gameplay and collision belong to integration.

`case`, `bezel`, `enamel`, `crown`, `bow`, `hinge`, `cover`, `engraving`, `Hour`, `Minute`, `Collet`, `chain`, `bar`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Science Museum Group 1938-321](https://collection.sciencemuseumgroup.org.uk/objects/co590/pocket-watch-with-calender-in-silver-case-1840-1880) records 16 × 53 × 77 mm overall. This original open hunter adapts the silver case and enamel material. Link count and inscription are interpretive.

Original geometry, artwork, lettering and maps made for Salt Creek. References supply historical information only. No third-party media are included. Unspecified details, wear, colour and story connections are artistic interpretations.

## Optional Godot driver

Tested on an imported GLB in an isolated Godot 4.7.2 scene. Attach to a new Node under the imported root. Supply the existing day_cycle group with decimal time_of_day. Set offset_minutes to zero for standard time. Call stop() before detaching the hands.

```gdscript
extends Node
# Attach as a child of the imported watch root.
@export var offset_minutes := 4.0
@onready var hands = [get_parent().find_child("Hour", true, false), get_parent().find_child("Minute", true, false)]
var cycle: Node
var stopped := false
func _ready():
 cycle = get_tree().get_first_node_in_group(&"day_cycle")
 update_now()
func set_time(town_hour: float):
 if stopped: return
 var h = fposmod(town_hour + offset_minutes / 60.0, 12.0)
 hands[0].rotation.z = -deg_to_rad(h * 30.0)
 hands[1].rotation.z = -deg_to_rad(fposmod(h * 60.0, 60.0) * 6.0)
func update_now():
 if is_instance_valid(cycle) and is_instance_valid(hands[0]) and is_instance_valid(hands[1]):
  set_time(cycle.time_of_day)
func _process(_delta):
 update_now()
func stop():
 stopped = true
 set_process(false)
```
