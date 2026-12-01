# The trestle lab, round 3: the rails torn at the hole, the train off the end, coupled till it lands (2026-11-30, #658)

Sean, 2026-11-04: "the tracks ending and the train flying through a hole in the tracks - maybe taking
the timbers with it or just flying down - the train all still connected together until it hits the
ground"; and on #658: nothing scripted, a poor job gives a poor result, the track as it really
behaves. Round 2's gorge (`routes/gorge.json`, 130 m, the rail 26 m over the river), headless on this
workspace's VM; "at Sean's" is x0.65. Each run a fresh game (`collapse_runs.py --round3=1`).

## What changed

- **The rails as iron** (`Trestle.bear`, every tick, the 1D train's axles and the wreck's trucks): a
  wheel past what a rail carries from its standing ties (`rail_moment`, 16.5 kN m: a 56-60 lb rail's
  ~4 in^3 at iron's 250 MPa; an engine's axle ~0.4 m past the last tie) tears it off its spikes. This
  replaces `rail_span`, which was only checked when the bridge's loads were (never while it was
  coming down): the engine used to roll across a 19 m hole on the rails' two 8 m cantilevers.
- **Track over a long hole hangs** (`_hang`): a rail with every tie gone hangs from its joint bars
  on the rails either side (a pin each joint), a washout's track, and lets go when the pull of what's
  on it passes the joint's bolts in shear (`joint_pull`, 190 kN). Under the engine: 760 kN.
- **Only a charge at the rail cuts it** (`TrackChunk.cut_rail`): FM 5-250's rail cut, half a pound of
  TNT against a rail 5 in high or less (a stick is 0.2 kg; a bundle cuts), the lengths either side
  standing on their ties. Bundles at a bent's feet, 26 m down, never touch the rails.
- **The deck comes down** (two faults found on the way, both round 2's "stopped on what was left"):
  a blown bent's tower stood at deck height on the two long braces to the next bent (a static shelf
  to the physics: `_tear_framing` now drags them off with it), and a top story fell as one body with
  the ties lying over a stringer that stayed, hooked round it (`_clump_with` now by layer; a falling
  piece doesn't touch the standing members that rested on it).
- **Coupled till it lands** (`TrainWreck`, kind `fell`): no coupler lets go till the first car is
  down, nor while a car at it is in the air; then the jolt and the joint's strain part them.

## The range of jobs (`runs/table3.md`, 30 runs; three each with the train)

| Job | With the train at 40 km/h | Engine carried past the end (m) |
|---|---|---|
| one bundle on one post | held 1, wedged 1, dropped through 1 (of 3) | - |
| two bundles, the inner posts | held 3 of 3 | - |
| one bent | held 2, wedged 1 | - |
| two bents | dipped in 2, went over 1 | 12-14 |
| two bents, both rails cut over them | dipped in 2, wedged 1 | 5-6 |
| three bents (the feet only) | went over 3 of 3 | 12-15 |
| **three bents, both rails cut at the hole's ends** | **went over 3 of 3** | 12-14 |
| the same fired early (~11 s before) | over 2, dipped 1 | 11-14 |
| the same fired late (~2 s before) | over 3 of 3 | 13-14 |

"Held": the engine stopped on the bridge; "wedged": down in the hole short of the floor; "dipped":
into the gorge, over the end under 3 m/s; "went over": over at 5-7 m/s. With no train, three bents
at their feet leave the rails hanging across the hole (2-4 lengths); with the rails cut too, they end
at the cuts, the loose lengths hanging from their far joints.

- **The couplers:** none let go before the first car had landed, in all 30 runs (the rule); none
  before the first car was 20 m down in 26 of the 27 runs with the train (in `two_under_40_r2` one
  went as a car landed on the wreck in the hole, before any car was 20 m down). The first goes as a
  car lands (the jolt), the rest as the cars pile in.
- **How far it carries:** 12-15 m past the end, not the ~25 m of a free fall from 11 m/s. That's the
  coupling: the engine's nose drops off the rail end (its rear truck still on the rail: pitch -2,
  -15, -28 degrees over 0.6 s), and coupled to the tender still on the deck it swings down from its
  coupler like a pendulum from a moving support, its horizontal speed going into the swing, and the
  cars follow it over one by one. A free engine would carry ~25 m; a coupled one doesn't, and the
  hole (~24 m) is about as wide as that.
- **What it takes with it:** 7-25 pieces of the bridge carried more than 4 m on: braces, posts,
  stringers, ties, guards and the hanging rails.
- **The frames (#492's gate):** no frame over 100 ms at Sean's (worst 59.5); the slow spell fails
  the half second on two and three bents (0.5-1.0 s; round 2: 0.5-2.4 s), passes on one bent and the
  poor jobs. Reported, not cut (#638 is Sean's).

## The valley's great trestle

`valley.md`: one run each of three bents and the proper job on bridge_c: both went over, 13-15 m on.

## Films

`films/` (960x540 under lavapipe): `r3_rim.mp4` (from a rise on the far rim, 60 m along, 22 m over
the rail), `r3_floor.mp4` (from the river's bank), `r3_platform.mp4` (you on the coach's front
platform), `r3_rails_end.mp4` and `r3_bents_only.mp4` (no train, from the deck: the rails ending at
the cut, and hanging across the hole). The sky renders black under this workspace's lavapipe (round
2's films had golden hour): not this round's change.

## Open

- The ties don't hang with the rails (they fall with the deck: their spikes let go first); a
  rope ladder of ties and rails is for later.
- A save doesn't keep the hanging rails' pins (they lie where they hung) nor a cut rail's place in
  the chunk's list (`TrackState` reads the whole rail gone).
- The far side's hanging rails and the edge stringers lying on the standing caps stay up by the deck.
