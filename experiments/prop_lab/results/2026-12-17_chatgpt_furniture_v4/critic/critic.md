# Blind critic: saloon table and chairs, set X and set Y (2026-12-17)

Benchmark: a believable, well-used saloon table and chairs of about 1882. Night colour weighted over day.

## Set X: square plank table, spindle-back chairs

- **Wood colour and finish: DIFFERENT.** At night it reads ash-grey, like weathered fence boards or driftwood, cooler and paler than the warm red-brown floor. An indoor saloon table would be oiled or shellacked and darkened by hands, not sun-bleached.
- **Wear and grime: CLOSE.** The knots, ring stains and carved tally marks are good period storytelling. The grime is even everywhere, though, with no darkening at the edges and corners where hands, boots and spills go.
- **Reads as one set: SAME.** Table and chairs share the same timber and tone. One chair back shows an odd red-maroon tint at night (chair_night, left); check its material.
- **Proportions and sturdiness: SAME.** The thick top, apron and square legs look heavy and stable. The chair seats have soft, rounded edges that read almost like a padded cushion; a plank seat should have crisper arrises (edge rounding radius ≤ 3 mm).
- **Sits in the room under lamplight: CLOSE.** The form fits, but the grey cast makes it look lit by a different, colder light than everything around it.
- **Breakage: DIFFERENT.** The struck board becomes a whole board of darker, finer-grained texture, so it reads as a swapped plank rather than damage. The splinters are chalk-white sticks and a "+" shape standing proud, far too bright. The graze shows no visible furrow along the grain.

## Set Y: round green-felt table on a pedestal, slat-seat chairs

- **Wood colour and finish: DIFFERENT.** The rim and pedestal are a lumpy grey-black mottle that reads as stone, bark or burnt crust, not turned or bent wood. The chairs are a plausible brown.
- **Wear and grime: CLOSE.** The rust-brown stains on the felt are good. The day felt is a bright mint (about sRGB 110,170,130 against the room), and the rim is uniformly crusted, so there is no sense of where hands rest.
- **Reads as one set: DIFFERENT.** The chairs are brown wood and the table is grey-black crust; they look like they came from two places.
- **Proportions and sturdiness: CLOSE.** The pedestal with a cross foot is period-right for a card table. The rim is very thick and bulbous, and the foot arms look thin for the top's mass. The slatted chair seats read more like porch or garden furniture than a saloon chair.
- **Sits in the room under lamplight: CLOSE.** At night the dark green felt sits well and reads as a gambling table. The rim goes black and loses all wood detail.
- **Breakage: DIFFERENT.** A ruler-straight white line crosses the whole felt diameter, reading as a drawn chalk line or seam, not a bullet tear. The entry splinters are again bright white. Torn felt should curl back to show dark wood beneath.

## Which reads more 1882

**Set X**, narrowly. A plain plank table with spindle chairs is the common saloon kit of the day, and its shape is right. Its problems are colour and damage, which are cheap to fix. Set Y's felt-top idea is the more specific period piece (poker and faro tables were baize-covered), but its rim material makes it read as wrong at every distance.

## Worst single fault

- **X:** the ash-grey, sun-bleached finish. It reads as outdoor wood in an indoor lamplit room.
- **Y:** the stone-like grey-black rim and pedestal. It is not wood, and it does not match its own chairs.

## Fixes

**X**
- Base albedo: shift from grey to a warm, handled pine/oak, about sRGB(118,82,50) on the top and sRGB(100,68,40) on the legs.
- Grime: an edge and corner mask darkening to about sRGB(62,42,26); keep the rings and tally marks.
- Finish: top roughness about 0.5 (worn shellac sheen where arms rest), legs about 0.75.
- Seats: crisper edges, same albedo as the table.
- The red chair: fix the material or vertex colour that tints its back.
- Breakage: keep the original board texture and add the damage on top. A dark entry hole about 9–11 mm across, with a ring of raised fibres in about sRGB(170,130,90), not white. The graze should be a 6–10 mm wide furrow, 150–250 mm long along the grain, showing fresh wood in about sRGB(165,120,78) with darker charred edges. Splinters lie nearly flat, no taller than 3–5 mm.

**Y**
- Rim and pedestal: real wood, about sRGB(92,58,34), varnish roughness about 0.4, with the varnish rubbed through to about sRGB(130,92,58) on the rim's upper edge. Drop the grey-black crust.
- Rim: reduce its thickness by about 30%, and thicken the foot arms by about 25%.
- Felt: about sRGB(40,84,54) in daylight, dulled by about 15% under lamplight; keep the stains.
- Chairs: the same wood as the rim. A solid or two-board seat rather than open slats.
- Breakage: replace the full-length line with a felt tear 40–80 mm long and 6–10 mm wide along the bullet's path. Curl the felt edges up 2–3 mm and show dark wood about sRGB(70,48,30) beneath, with a small dark hole at the entry. No white.

**Both:** no splinter or fresh-wood colour brighter than about sRGB(180,140,95); white reads as plastic or chalk at every distance.
