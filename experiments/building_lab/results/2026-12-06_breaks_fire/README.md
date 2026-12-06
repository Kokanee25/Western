# #1629 B3: RoomLight follows breaks and fire (GPU, RTX A4000, 1280x720)

Film: `gpu-renders` branch, `b3-break-film-5/b3/b3_break_film.mp4` (20 s, 30 fps; made by
`experiments/building_lab/saloon_b/break_film.gd`): saloon B's store room at night, its back wall shot through (3-4.2 s), a
1.5 kg charge outside (8 s), then the wreck burning (12.5 s). stills/ four frames; frames.csv every frame (its wall time, RoomLight's
own, the house's fill, enclosure, the fire's and the lamps' flux); frames.txt the summary; critic.md the one blind round.

The house's fill (InteriorAmbient, night): 0.451; the shots 0.448 within 0.5 s (enclosure 0.898 -> 0.893); the charge 0.449 ->
0.426 by 0.5 s, 0.395 by 2 s (enclosure 0.838: the hole, and the lamps' rays now leaving); the fire 0.393 -> 0.508 (its lights'
flux 175 beside the lamps' 557).

Frame times (GPU pod, the frame save left out): median 153 ms (the pod's CPU and the readback), 160 frames over 1.25x the median,
**none of them by RoomLight** (every one is still over without RoomLight's time: the blast's physics); RoomLight median 1.37 ms,
p99 6.4, worst 17.0 at 1.1 s after the charge (each break walked every lamp: since moved to once a tick, `_recast_broken`).
Headless here, same script, after that: RoomLight median 1.27 ms, worst 9.4; main's 1.36 and 10.0.

Tests (`tests/test_room_light.gd`): the undertaker's left wall blown out: fill 0.142 -> 0.098 (x0.69) for an open share of 0.175,
within a second; a wall charred through: its bounce 0.546 -> 0.199, the lamp's albedo 0.249 -> 0.184; twelve floor boards
alight with the lamps out: fill 0.006 -> 0.293.

GPU jobs: b3-break-film no pod ($0), -2 a pod without Vulkan present ($0.03), -3 rendered by day (the missions table's dawn
reset the clock: $0.09), -4 a pod without Vulkan present ($0.02), -5 the film ($0.04). $0.18 in all.
