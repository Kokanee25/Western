# Salt Creek Hotel · Drop-door mouse trap

0.0900 × 0.1500 × 0.2200 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 1,444 | 21 | 3 × 1024² |

One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `mouse_trap` with `pbr:mouse_trap`. Tabletop live trap. Release catch about X, then slide gate down 63 mm and rock treadle about X. Lift the door to reset. Duplicate as needed. Gameplay and collision belong to integration.

`floor` (Z), `rear` (X), `sill_1` (Z), `rail_1` (Z), `guide_1_0` (Y), `guide_1_1` (Y), `wires_1`, `sill_3` (Z), `rail_3` (Z), `guide_3_0` (Y), `guide_3_1` (Y), `wires_3`, `lintel` (X), `bridge` (X), `roof`, `gate` (X), `eye`, `catch`, `staple`, `treadle` (Z), `bait`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[National Trust 1332170](https://www.nationaltrustcollections.org.uk/object/1332170) records a 220 × 90 × 150 mm wooden trap. [Early American wooden trap](https://www.sothebys.com/en/buy/auction/2022/the-william-k-du-pont-collection-important-americana-from-rocky-hill/american-oak-and-walnut-mouse-trap-early-19th) supports the period. Latch, slot and dimensions of the entrance are an interpretation.

Original geometry, artwork, lettering and maps made for Salt Creek. References supply historical information only. No third-party media are included. Unspecified details, wear, colour and story connections are artistic interpretations.

## Optional Godot driver

Tested on an imported GLB in an isolated Godot 4.7.2 scene. Attach to a new Node under the imported root. Connect the gameplay trigger to trip(). The gate falls 63 mm after the treadle releases. Call reset() to rearm.

```gdscript
extends Node
# Attach as a child of the trap root. Call trip() on contact, reset() to rearm.
var pieces := {}
var rest := {}
var elapsed := -1.0
var travel := .063
func _ready():
 for key in ["gate","eye","catch","bait","treadle"]:
  pieces[key] = get_parent().find_child(key,true,false)
  rest[key] = pieces[key].transform
 set_physics_process(false)
func reset():
 for key in pieces: pieces[key].transform = rest[key]
 elapsed = -1.0
 set_physics_process(false)
func trip() -> bool:
 if elapsed >= 0.0: return false
 elapsed = 0.0
 set_physics_process(true)
 return true
func pose(t: float):
 var a = clampf(t / .052,0,1)
 pieces.treadle.rotation.x = -.065 * a
 pieces.bait.position.y = rest.bait.origin.y - .003 * a
 pieces["catch"].rotation.x = -.32 * a
 var fall = maxf(0,t-.052)
 var drop = minf(travel,4.905 * fall * fall)
 for key in ["gate","eye"]:
  pieces[key].position = rest[key].origin - Vector3.UP * drop
 if drop >= travel: set_physics_process(false)
func _physics_process(dt):
 elapsed += dt
 pose(elapsed)
```
