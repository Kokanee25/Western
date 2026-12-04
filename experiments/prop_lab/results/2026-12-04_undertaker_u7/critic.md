# Blind critic: the undertaker's props, U7 (#1506)
Given only the five target panels (showroom, workroom, coffins, embalming, ice) and ten game renders, and a list of the props to find. A fresh sub-agent; condensed.

## Showroom
- Coffins and casket on trestles: CLOSE (handles flat white "plastic", lids flat slabs). Child's coffin by the window: CLOSE (boxy, "a little cabinet").
- Price board: CLOSE (black board, chalk rows read; easel legs not seen). **Sample board of handles and plates: SAME.**
- Order counter, book, ink: DIFFERENT (the counter's wood reads rough stone or brick; no ink seen). **Chair: SAME.**
- Linens and satin sample: DIFFERENT ("stiff stacks of white plates"; satin not found). Showroom sawdust: not found.
## Workroom
- Coffin half made with clamps: DIFFERENT: "a grey trough", no pine colour, no taper, clamps not read, the curls "chain". (Backlit under the yard window: its looks are `pbr:coffin_pine` and `pbr:coffin_half`.)
- Clamp rack: CLOSE (handscrews read, flat; bars not seen). Boards: CLOSE (silver-grey, not yellow pine). Shavings: DIFFERENT ("chain on a tray").
- **Nail keg: SAME.** Lid on the bench: CLOSE/unclear (too small from there). Pine coffin on the floor: not found. **Tin pail: SAME.**
## Cellar
- Pine stack: CLOSE (colour right; "foam blocks", little taper). Leant lids: CLOSE (thin, dark, hard to count).
- Pump on its table: DIFFERENT (the hose and tray good; the pump oversized, though it matches the target's). Linen shelf: CLOSE (plate-like).
- **Galvanised pails: SAME** (U6: DIFFERENT, "a dark bucket"). Wet sawdust and meltwater: DIFFERENT ("doormats", flat grey decals, white dash artefacts).

## Five biggest faults
1. The ice isn't ice. ice_bin (300,220,480,320)
2. The half-built coffin can't be recognised (dark grey, clamps and curls unread). workroom_east (260,190,450,390)
3. The wet floor by the ice bin looks like decals. ice_bin (260,340,700,500)
4. Fabrics stiff: the linens "stacked plates", the satin sample missing. counter (380,205,450,230); ice (0,115,190,160)
5. Wrong finishes on hero props: the counter's stone-like wood, the white plastic handles, the pine coffins plain blocks. counter (270,195,825,520); store_west (425,222,640,332)
