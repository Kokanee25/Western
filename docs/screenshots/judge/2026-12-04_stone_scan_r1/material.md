# Materials judge: 2026-12-04_stone_scan_r1 (stone and lime)

Blind judge, rubric `docs/concept/judge/MATERIAL.md` ("Stone and lime"). Yardstick: the stone,
plaster and lime in the RDR2, Hunt: Showdown 1896 and KCD2 references (KCD2's gate tower ashlar and
whitewashed tower, Hunt's mill masonry). Crops are judged as the light shows them; the light's colour
is not graded. The saw-toothed sun-shadow edge was not noticeable in these crops.

Boxes are `x y w h` in the named crop's own pixels.

---

## S1: coursed rubble in lime (new / few / old)

Crops viewed: S1_{new,few,old}_{near,far}.

| check | result | evidence |
|---|---|---|
| 1. Real stuff | **FAIL** | The rubble itself is convincing: hammer-faced stone of uneven size with real relief, close to the yardstick. But (a) it reads as tight dry-laid fieldstone: the "thick lime joints" are barely there, the stones nearly touch with dark cracks between them (S1_new_near `560 400 140 200`, `880 380 140 300`); no pale lime bed is visible anywhere. (b) The dressed quoins at 5 m read as flat panels of a stock cracked-sandstone texture, not tooled blocks (S1_old_far `0 0 125 360`). |
| 2. Age reads | **FAIL** | New, few and old are the same wall with an overall darkening of a few percent (mean difference new to old about 10/255). No fresh pale pointing on new; no eroded, greyed joints, crust, rising damp at the foot or streaks under the coping on old. Compare S1_new_near and S1_old_near `0 0 1400 780`; S1_new_far and S1_old_far `120 0 440 360`. |
| 3. No tile tells | PASS | No repeat and no ruled courses in the rubble at either distance. |
| 4. Stone to stone | PASS | Sizes, shapes, tones and set differ naturally; some stones greyer and lichen-dark (S1_new_near `80 70 320 260`), others buff; not noise. |
| 5. Edges and joints | **FAIL** | Rubble joints are good shadowed gaps. The quoins are not: their joints are hairline drawn lines with no recess and no knocked arris, and the block faces are flat (S1_old_far `0 68 125 12`, `0 155 125 12`, `0 240 125 12`). |
| 6. Holds at distance | PASS | At 5 m the rubble still reads as a stone wall with depth; no shimmer or mush. (The quoins are the weak part, counted above.) |

**Grade: game** (new, few and old alike). The rubble face alone is near the yardstick; the tells are
the missing lime joints, the flat quoins and the ages being one wall.
**Best age:** none stands out (they are near-identical); new is cleanest.
**The one change:** give the joints real lime: a recessed, pale, visible mortar bed between the
stones that the ages then act on (fresh and flush when new, eroded back and grey when old, with damp
and dirt at the foot). That fixes "real stuff" and "age" at once.

---

## PL1: lime plaster on stone, whitewashed (new / few / old)

Crops viewed: PL1_{new,few,old}_{near,far,saloon_night}.

| check | result | evidence |
|---|---|---|
| 1. Real stuff | PASS | Reads as a soft, hand-floated lime coat over an uneven wall: low trowel ridges, slight undulation, a chalky matt wash. Not drywall. Holds by lamplight too (PL1_new_saloon_night). |
| 2. Age reads | PASS (weak) | New is clean; few has the wash flaking; old adds grime smudges, most in a band across mid-height at 5 m (PL1_old_far `0 120 560 170`). Believable steps, but few and old share the identical flake map, and there are no scuffs low or rub where shoulders go: the grime is soft blobs, not use. |
| 3. No tile tells | **FAIL** | On few and old the flaking is one even camouflage of grey blots spread across the whole wall with no reason to it (not concentrated low, at corners or where hands go); at 5 m it reads as a stamped pattern (PL1_few_far `200 0 360 240`, PL1_old_far `250 0 310 200`). |
| 4. Stone to stone (here: wall variation) | PASS | Thickness and flatness of the coat vary softly the way a real wall does. |
| 5. Edges and joints (here: flake edges) | **FAIL** | Flake edges are flat colour boundaries: the lost wash shows only a slightly greyer plaster, with no lifted film edge, no step in thickness and no darker plaster or stone beneath (PL1_old_near `940 0 400 300`, `560 560 300 200`). |
| 6. Holds at distance | PASS | New reads as a plastered wall at 5 m, not a card; few and old hold as a wall, their tell is the pattern (check 3). |

**Grade: game** (new is near the yardstick on its own; few and old are game).
**Best age:** new.
**The one change:** drive the flaking by place and give it a film edge: wash lost low (kicked, damp)
and where men lean, at the corners and round the door, sound elsewhere; each flake a slightly raised,
sharp edge with darker bare plaster under it; and a separate, larger map for old than for few.

---

## PL2: bare rubble whitewashed (new / few / old)

Crops viewed: PL2_{new,few,old}_{near,far,saloon_night}.

| check | result | evidence |
|---|---|---|
| 1. Real stuff | **FAIL** | The stones are real, but the whitewash does not read as a coat: the stones are tinted grey-beige while the joints are bright white lime, the opposite of a brushed wash that covers stone and joint alike and pools in the hollows. Several joints show blue-black empty voids no brush would leave (PL2_new_near `60 600 130 80`, `500 440 160 60`, `1100 380 220 60`). |
| 2. Age reads | **FAIL** | New and few are near-identical; old adds only a few brownish blotches on single stones (PL2_old_near `490 340 190 120`, `1240 100 160 170`) and a mid-height smudge band at 5 m (PL2_old_far `0 120 560 150`). No wash flaking off the stone faces, no grimy lean band at 1 m, no scuffs at the foot. |
| 3. No tile tells | PASS | No repeat within the wall. Note: this is the very same stone layout as S1, stone for stone (compare S1_new_near and PL2_new_near); if both appear in one building the player will see the same wall twice. |
| 4. Stone to stone | PASS | Natural variety of size, shape and set, as S1. |
| 5. Edges and joints | PASS | Joints read as recessed gaps in shadow and the arrises are broken and worn; only their blue-black colour is wrong (counted under 1). |
| 6. Holds at distance | **FAIL** | At 5 m in golden light the relief collapses and the wall reads as pale crazy-paving with thin drawn outlines, a flat card (PL2_new_far `100 0 460 360`, PL2_few_far `100 0 460 360`). |

**Grade: game** (all three ages).
**Best age:** old, by a little (its stains give it some life).
**The one change:** make the whitewash a coat over everything: the same chalky white on stone and
joint, thicker in the hollows and the joints (filling them, never blue-black), thinner and breaking
on the proud faces so the stone shows through there; that also restores relief at 5 m and gives the
ages something to wear away.

---

## Summary

| swatch | new | few | old | best age | worst tell |
|---|---|---|---|---|---|
| S1 | game | game | game | new | ages identical; no visible lime joints; flat drawn quoins |
| PL1 | near the yardstick | game | game | new | flaking is an even stamped camouflage with flat edges |
| PL2 | game | game | game | old | wash tints stones but not joints (blue-black voids); flat card at 5 m |
