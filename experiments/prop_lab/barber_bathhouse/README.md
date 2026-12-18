# Salt Creek · Barber & Bathhouse

![The two stations with the octagon clock](barber_clock/previews/stations.jpg)

[Counter](rooms/counter.jpg) · [Regulars](rooms/regulars.jpg) · [Waiting wall](rooms/decor_waiting.jpg) · [Boardwalk](rooms/boardwalk.jpg) · [Back rooms](rooms/backrooms.jpg) · [Private bath](rooms/decor_bath.jpg) · [Running clock](barber_clock/previews/runtime.jpg)

These are the 12 models for [lot 13](../../../docs/briefs/buildings/barber-plan.md) and seven
wall pieces. Each directory contains its editable Blender source, embedded GLB, PNG maps,
references and JPEG inspection views at 1, 3 and 10 metres. Use the second dressing case
revision and The Lark. The four full-size picture inserts live in [art](art/).

## Game integration

The Lark is ready through `PropKit.spawn(&"barber_clock")`. Its definition and model live in
the main project's [prop library](../../../assets/props/kit/barber_clock.json). The kit adds
the glass and uses the town clock, support and damage systems. See [the regression test](../../../tests/test_wall_clock.gd).

The remaining models are source assets pending kit integration. This directory has a
`.gdignore` to keep Blender files, review pictures and duplicate materials out of game
imports. Give the barber's price board its own kit ID when promoting it, since the game
already has a price_board. Room views are studies. They do not place a building in the valley.

Open [pole_break](pole_break/README.md) separately in Godot 4.7.2 for the standalone impact and
fracture demo. Its collision shapes apply only to the demo.

## Model index

| Asset and references | LOD0 triangles | LOD1 triangles | Inspection |
| --- | ---: | ---: | --- |
| [barber_pole](barber_pole/README.md) | 9,848 | 3936 | [Front](barber_pole/previews/front_1m.jpg) · [Detail](barber_pole/previews/close_1m.jpg) |
| [dressing_case](dressing_case/README.md) | 9,698 | 3726 | [Front](dressing_case/previews/front_1m.jpg) · [Detail](dressing_case/previews/close_1m.jpg) |
| [bath_heater](bath_heater/README.md) | 9,668 | 3924 | [Front](bath_heater/previews/front_1m.jpg) · [Detail](bath_heater/previews/close_1m.jpg) |
| [barber_chair](barber_chair/README.md) | 5,824 | 2662 | [Front](barber_chair/previews/front_1m.jpg) · [Detail](barber_chair/previews/close_1m.jpg) |
| [hone](hone/README.md) | 912 | — | [Front](hone/previews/front_1m.jpg) · [Detail](hone/previews/close_1m.jpg) |
| [barber_washstand](barber_washstand/README.md) | 5,792 | 2326 | [Front](barber_washstand/previews/front_1m.jpg) · [Detail](barber_washstand/previews/close_1m.jpg) |
| [mug_case](mug_case/README.md) | 5,620 | 1926 | [Front](mug_case/previews/front_1m.jpg) · [Detail](mug_case/previews/close_1m.jpg) |
| [strop](strop/README.md) | 2,360 | — | [Front](strop/previews/front_1m.jpg) · [Detail](strop/previews/close_1m.jpg) |
| [bath_tub](bath_tub/README.md) | 4,378 | 1908 | [Front](bath_tub/previews/front_1m.jpg) · [Detail](bath_tub/previews/close_1m.jpg) |
| [cold_water_tank](cold_water_tank/README.md) | 5,580 | 2504 | [Front](cold_water_tank/previews/front_1m.jpg) · [Detail](cold_water_tank/previews/close_1m.jpg) |
| [razor](razor/README.md) | 1,400 | — | [Front](razor/previews/front_1m.jpg) · [Detail](razor/previews/close_1m.jpg) |
| [shaving_mug](shaving_mug/README.md) | 1,484 | — | [Front](shaving_mug/previews/front_1m.jpg) · [Detail](shaving_mug/previews/close_1m.jpg) |
| [river_bather](river_bather/README.md) | 824 | 328 | [Front](river_bather/previews/front_1m.jpg) · [Detail](river_bather/previews/close_1m.jpg) |
| [mountain_print](mountain_print/README.md) | 824 | 328 | [Front](mountain_print/previews/front_1m.jpg) · [Detail](mountain_print/previews/close_1m.jpg) |
| [mule_print](mule_print/README.md) | 824 | 328 | [Front](mule_print/previews/front_1m.jpg) · [Detail](mule_print/previews/close_1m.jpg) |
| [railway_photo](railway_photo/README.md) | 824 | 328 | [Front](railway_photo/previews/front_1m.jpg) · [Detail](railway_photo/previews/close_1m.jpg) |
| [price_board](price_board/README.md) | 732 | 268 | [Front](price_board/previews/front_1m.jpg) · [Detail](price_board/previews/close_1m.jpg) |
| [peg_rail](peg_rail/README.md) | 2,948 | 1076 | [Front](peg_rail/previews/front_1m.jpg) · [Detail](peg_rail/previews/close_1m.jpg) |
| [barber_clock](barber_clock/README.md) | 3,924 | 1496 | [Front](barber_clock/previews/front_1m.jpg) · [Detail](barber_clock/previews/close_1m.jpg) |
