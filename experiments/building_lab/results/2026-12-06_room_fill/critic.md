# Blind critic: interiors with each room's fill from its own light (#1611 B2, fill_gain 4)

Given: renders/ (the eight GPU views at fill_gain 4) and no other context; asked for placement, what places it, the light, top three.

**Placement: larger indie 55%, AA 25%, small indie 20%** (B1's cellar alone: larger indie, low end, 65%).

**Its top three:** (1) the people (skin, faces, poses); (2) wear and variety in the materials (floors, walls, props' edges, a view
behind the windows); (3) grounding and air: contact shadows and AO, haze in the light, the crushed blacks lifted, the store's and
saloon's light falling off from a source rather than filling.

**Dark but textured (B2's aim):** the coffin store's left plank wall and its stone pillar (B1's critic: crushed), the dispensary's
drawers, the store's floor and posts at night. **Still crushed:** doorways into unlit rooms (doctor_night, the saloon's left), the
coffin store's bottom-left corner, the dispensary's floor by day. **Read flat:** the store by day, the saloon's cream walls at night.

---

The critic's answer, as given:

## 1. Placement
Larger indie 55%, AA 25%, small indie 20%. The lighting and the size of the rooms go past small-indie work. The people, the simple prop shapes and the clean materials keep these well short of AAA.

## 2. What places it there
1. **The people.** Faces and bodies are stiff and low in detail, and the bald men's skin has a smeared, chalky texture (saloon_b_bar (300,250,360,345) and (430,245,500,375)). The poses read as mannequins (saloon_b_bar_room_night (50,295,190,450)).
2. **Boxy props with plain surfaces.** The coffins are flat panels with no grain, wear or joinery (undertaker_coffins (100,345,490,540)). The exam table and its cushion are simple blocks (doctor_night (365,200,730,480)). The crates and sacks look like placeholders (store_shop (565,320,760,385)).
3. **Clean, repeated materials.** The floors are one glossy orange-red plank tile repeated everywhere, with no scuffs, dirt, spills or worn paths (saloon_b_bar_room_night (0,380,960,540), doctor_night (0,300,620,540)). The walls are spotless painted boards. The dispensary window is a blown-out white smear with no view behind it (doctor_dispensary (215,70,335,175)).
4. **Sparse dressing.** The store has a large empty floor and few goods on show (store_shop (90,390,880,540)). The saloon's back wall and the corners under the gallery are bare (saloon_b_bar_room_night (240,230,450,320)).
5. **No air and weak contact.** No haze, smoke or dust in the light; objects sit on the floor with almost no contact shadow (store_shop sacks (685,340,760,380), saloon chairs (670,320,880,410)). The ceiling of saloon_b_bar is covered in regular bright dots that look like a grid of light hits rather than real lamps (150,0,460,90).

## 3. Light
- **Lamps and windows light their rooms?** Mostly yes. The doctor's wall lamp clearly lights the table and floor (doctor_night). The embalming lamp throws a strong shadow of the pump onto the stone (undertaker_embalming_shelves (300,230,420,320)). In the store by day, sun streaks cross the floor. The saloon at night is less clear: its walls are evenly warm (saloon_b_bar_room_night (0,180,240,300)), and the chandelier and sconces do not clearly account for that light.
- **Crushed to flat black:** the doorway into the unlit room in doctor_night (455,15,535,215); the bottom-left corner of undertaker_coffins (0,360,100,540); the floor in the bottom-left of doctor_dispensary (0,450,260,540); the left doorway in saloon_b_bar_room_night (0,245,40,320).
- **Dark but still showing texture:** the plank wall on the left of undertaker_coffins (0,100,320,350); the drawer cabinet in doctor_dispensary (220,300,480,460); the floor in the foreground of store_shop_night (100,400,880,540); the left pillar in store_shop_night (15,40,85,525); the stone pillar on the right of undertaker_coffins (640,0,960,540).
- **Flat or evenly filled:** store_shop by day (walls and ceiling a uniform grey-green, little falloff from the windows (100,180,800,320)); doctor_dispensary evenly dim; the saloon's cream walls at night too evenly lit.
- **Colour from bounced light:** some. The doctor's floor sends warm light up onto the table's underside (doctor_night (390,300,650,420)); the embalming room's stone is warm from its lamp; the saloon's wood-on-wood is believable. The store by day misses it: an orange floor in sunlight leaves the grey walls and white pillars cold (store_shop (0,330,960,420)). The cellar's grey stone does not grey the coffin beside it.

## 4. Top three
1. **Better people.** Skin textures and faces; relaxed, weighted poses.
2. **Wear and variety in materials.** Dirt, scuffs, worn paths, varied boards, grime; bevelled edges, grain and joinery on props; a real view behind the windows.
3. **Grounding and air in the light.** Contact shadows and AO under objects and in corners, a little haze in the light; lift the crushed blacks; make the store's and saloon's light fall off from a source instead of filling the room. Then more dressing.
