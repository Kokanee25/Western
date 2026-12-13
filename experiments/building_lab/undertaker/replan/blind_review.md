# #1857 plan B: the blind walk-through (2026-12-12)

Two fresh reviewers saw only `plan_B_built.png`, `hearse.png` and eight walker screenshots (`build/walk/`, the
dev bridge in the valley), not the issue, the code or my reasoning: one as a player walking in from the street,
one as an 1880s carpenter who has helped an undertaker. One round each.

## What they found, and what was done

| # | Finding (who) | Done |
|---|---|---|
| 1 | The viewing room has a second door, straight into the workroom: the family hears the saw, smells the glue, and can walk into the shop (both) | **Fixed:** that door shut up; the viewing room's one door is from the showroom |
| 2 | From the street door you see through the showroom and workroom to his cookstove (both) | **Fixed:** his room's door moved from 5.4 to 4.2, off the line |
| 3 | The shut trap showed gaps along its long sides, joists showing (builder) | **Fixed:** its long edges moved onto board joints (8.92-9.76) |
| 4 | The trap doesn't read: no ring, strap hinges, or hoist over it (both) | Dressing: a ring and strap hinges on the leaves, a beam with block and tackle over it (the next step) |
| 5 | The body comes in at the yard door into the workroom, about 8 m past the bench to the body room (builder) | **Sean's choice A** below |
| 6 | The bulkhead could take the body down on a slide, the trap kept for coffins (builder) | **Sean's choice B** |
| 7 | The hearse shed: one stall for a two-horse team, the tongue raised to fit, no room for the team to turn (both) | **Sean's choice C** |
| 8 | The cellar stair is about 0.8 m between its rails, too tight for a coffin (both) | As meant: men walk it; bodies and coffins go by the trap (the walk-through's moments 2 and 4) |
| 9 | The cellar as an embalming room needs a vent or area window, a drain or sump, and water to the pump (builder) | Dressing: a grating to a sump under the table, a vent shaft, a cistern pipe |
| 10 | The upright coffins in the window show their backs to the room (player) | As meant: they face the street; the showroom's own stock is on the trestles |
| 11 | A post stands in front of the body room's door (player) | **Fixed:** the loft's summer-beam post moved from the showroom (z 4.9) to z 6.438, on the body room's wall line behind the showroom's back wall. The first GPU film's walker caught on it on the way from the viewing room to the body room |
| 11b | (The first GPU film) The walker caught on the body room's door leaf, open into the showroom on the way from the viewing room | **Fixed:** the plan rehearsal now reads the doors' leaves as built. It found the viewing room's leaf in the walk round the bier: now a 4 ft pair of parlour doors opening into the showroom. The body room's leaf is hung on its west jamb |
| 12 | The bulkhead's walls read as a wall stub from the yard (player) | Dressing: its doors and frame (the art step) |

## Sean's choices

**A. The body room.** Now the body room is in the middle of the back half (the trap, the stair) and the body
comes in at the yard door through the workroom. The other way: swap them, putting the body room against the
yard wall with its own wide door and the workroom west. That's shorter, and the body never passes the bench. It
means re-framing the floor (the trap and the stair well move) and the cellar under it, about a day's work.

**B. The body down by the bulkhead.** Now the body goes in through the workroom and down the trap. The other
way: from the hearse straight down the bulkhead (beside the yard door) on a plank slide into the cellar, the trap
kept for coffins coming up. That's what many cellars had, and it would make the trap a second way, not the only
one.

**C. The hearse's team.** One stall in the shed; the hearse goes in by hand with its tongue raised. The team
can't turn in the 9.8 m yard; it's unhitched and walked out. Either the second horse is hired from the livery
(as now), or the shed gets a second stall and narrows the hearse's bay. The hearse's bay can't spare it: it's
3.76 m for a 1.75 m hearse, so a second stall of 1.8 m leaves 1.96 m.

# #1897: the dressed building, blind (2026-12-13)

Three fresh agents saw only the 14 walk pictures (`walker.py`'s `u_shots.txt`), the two golden views and
the plan: a player, an 1880s builder, and the art critic against the sheet (its report and crops in
`docs/screenshots/judge/2026-12-13_undertaker_dressed_r1/`).

## Round 1: what they found, and what was done

| Found | By | Done |
|---|---|---|
| The sign board blank | player, builder | No lettering existed for UNDERTAKER: `tools/textures/painted_letters.py` draws it free (DejaVu Serif Bold, white lead, dark shade), "COFFINS · CASKETS · CABINET MAKING" under it |
| Daylight between the joists over the cellar's side walls | player, builder | Solid blocking between the joists' ends over both side foundations (the floor's `blocking`) |
| Sky in triangles between the hearse shed's gables and its roof | player, builder | Barge boards up each rake (`_shed`): the gable boards are cut square |
| A rust band across the hearse shed's door leaves' heads | player, builder | Their wood stretched over a 1.3 m box; leaves of planks don't carry each other in the load-path analysis (two tries): `after slice` |
| The trap a blue-grey patch, "a texture fault" | player, builder | Its leaves took the plain floor wood (no surface rule matched `floor/ground/trap/leaf`): now the floor's own |
| The stock room's rack "broken": a diagonal board, a post through a coffin | player, builder | Its bare upper-bay bearers, seen end-on; a stack of coffin boards on that bay (and the cellar rack's) |
| Upright coffins standing in the showroom's walk | player | Moved up to the glass (their backs 1.25 m from the front, was 1.6; at 1.0 they crowded the sheeted body laid in the window, found in round 2) |
| No hoist over the trap | builder | It is there (a wall jib at 2.55 m, its block over the trap's middle), above the pictures' frame; lowering it blocks the coffin hoisted up (walkthrough: -0.25 m), so it stays |
| The bulkhead has no doors; it reads as a dead end from below | player, builder | Its doors stand open, leant past upright over the cheeks (`bulkhead.gd`); the cellar's shot looked up the steps at the end wall. Kept |
| The "pitcher pump" has no sink | builder | It is the arterial embalming pump on its stand, not a water pump; the water is the lead pipe's cock over the pail |
| The viewing room's coffin empty | player | The mission's body goes there (No Law, No Justice); the room is dressed for it |
| Double front doors, one long show window | builder | Plan B's (Sean, #1864): coffins go out by the side door's ramp; kept |
| A longer hearse with a rear door; a manger and harness pegs | builder | The hearse kit and the stall: `after slice` |
| Interiors dark olive, not bright whitewash; hard lamp circles; the cellar too clean and evenly lit; the shed's wood charcoal | critic | The look's lighting and the material library's, not this building's: noted for the art lane's look pass |
| No black mourning blinds | critic | The windows' blinds are drawn (the spec's); their colour is the library's: noted |

## Round 2: confirming (the same two roles, fresh, on new pictures)

Fixed by both: the sign, the cellar's daylight, no sky in the shed. The trap: fixed for the builder ("two
leaves with a seam and iron strap hinges"), still too cold a grey for the player. Both still read the stock
room's rack as broken: from the shot's low, close camera the bearers and the board stack cross the bottom
coffin's lid in the picture; in the building nothing touches (the stays-put test, the coffins' boxes clear
of the rails). Still open, for the art lane's next pass (`after slice`): the shed doors' rust band, a grey
slab under the hearse, the sign's letters low behind the porch roof from close in, the bulkhead seen from
below (its open doors lean outside the stair's frame), the hoist not in any shot, a ring to lift the trap.
Found in round 2 and fixed: the window coffins, moved up to the glass, crowded the sheeted body laid in the
window (backs now 1.25 m). The "perforated cooling board" in the showroom is that body, laid out under a
sheet in the window as plan B's clues ask.
