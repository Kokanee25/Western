# Blind critic: undertaker's props, u18 (renders_after)

The critic was a fresh agent that hadn't seen the work. It compared the props only against the targets in
`2026-12-03_undertaker_u1/r2/targets/` (showroom, parlour, coffins, embalming).
Crop boxes are `image x0,y0,x1,y1` on the 960x540 renders.

## 1. Per room

### Embalming room (cellar): about 50% of the way to the reference

- **Embalming table: DIFFERENT.** The reference has a narrow zinc tray with a raised lip and a drain hole, on rough wooden trestle legs. It reads as cold grey metal. The render's top is matte off-white/grey and split into three panels with visible seams. It looks like painted board or felt, not metal, and has no sheen even right under the lamp. The frame and legs are painted dark green-black, not wood. The table is also too big for the room: it looks long and wide like a billiard table and fills the cellar. The reference's table is roughly single-body width, with room to walk round it. The drain ring and the dark stain marks are present. Crops: `embalming.jpg 365,295,745,540`, `embalming_shelves.jpg 425,295,935,540`.
- **Pump on its side table: CLOSE (pump) / DIFFERENT (hose).** The reference has a cast-iron/brass pitcher pump with a long lever and a thick red rubber hose looped beside it. The render has a turned copper pump with a long curved lever. That reads well, but it is slightly oversized: as tall as the glass jar and it dominates a small table. It is also glossy copper all over, where the reference is darker and worn. The hose is a thin, dark-red coil lying flat on the table, not attached to the pump. It reads as a wire or cord, not a thick rubber hose. Crops: pump `pump_close.jpg 285,195,440,345`, hose `pump_close.jpg 465,262,565,308`.
- **Side table: CLOSE.** It is a small table with a dark green top and wooden legs. It has no white cloth under the instruments as the reference has, and the reference's table is longer and raw wood. Crop: `pump_close.jpg 300,240,590,480`.
- **Instrument tray: CLOSE.** It is a dark tray with steel tools. The reference lays the tools on a white cloth. Crop: `pump_close.jpg 445,220,525,275`.
- **Demijohns in wicker: CLOSE.** The shape and basketwork are right. The glass is opaque green and the baskets are pale and evenly woven. The reference's glass is milky and translucent, in darker, rougher baskets. Crop: `pump_close.jpg 590,285,890,530`.
- **Bottle shelf: CLOSE.** It is a wooden rack of uniform brown labelled bottles with coloured jars on top. It is plausible, but the rows are too regular, with identical bottles evenly spaced. The reference has mixed amber bottles and stoppered jars. Crop: `embalming_shelves.jpg 487,60,660,345`.
- **Bucket under/near table: CLOSE.** It is small and dark. The reference has a bright galvanised pail right under the table, and here it sits off by the pillar. Crop: `embalming.jpg 333,345,372,392`.
- **Light fitting: DIFFERENT.** The render has a small wall sconce. The reference has a hanging tin lantern over the table, which is the room's signature prop. Crop: `embalming.jpg 668,190,705,230`.
- **Missing:** the bench with folded white sheets and the wall shelf of folded linen. Both are prominent in the reference.

### Showroom: about 50%

- **Black cloth-covered casket: DIFFERENT.**
  - **Cloth:** the reference is covered in matte black cloth with soft edges. The render is glossy, hard-edged black, like a lacquered trunk or piano finish, with no cloth weave and no softness at the corners.
  - **Trim:** a thin white dotted stitch line runs round the lid edge. It reads as piping on a trunk. The reference has no light trim.
  - **Handles:** the reference has three bright silver bar handles on each long side, its most visible feature. The render's handles are small dark bars, seen only at the end, and almost invisible against the black.
  - **Nameplate:** a raised grey square on the lid, too big and too plain. It reads as a latch plate.
  - **Shape:** taller and deeper than the reference, so it reads as a chest.

  Crops: `showroom_coffins.jpg 60,215,405,540`, `showroom.jpg 230,278,410,440`. Nameplate: `showroom_coffins.jpg 170,255,228,288`. Handles: `showroom_coffins.jpg 85,395,122,468`.
- **Pine coffin on trestles: CLOSE.** It has a tapered toe-pincher coffin shape with silver handles, on sawhorse trestles. The grain and colour are good. The reference's showroom pine pieces are rectangular boxes with moulded lids. Crop: `showroom.jpg 390,265,516,333`.
- **White child's coffin: CLOSE.** The white coffin on its stand matches the white box in the coffins reference. It is far back and small. Crop: `showroom.jpg 525,260,582,292`.
- **Trestles: SAME.** These are A-frame sawhorses as in the reference. Crop: `showroom.jpg 455,320,505,385`.
- **Rolltop desk: CLOSE.** The pigeonhole top and drawers are right, but it is in the next room, small and pale. The reference puts it in the showroom with a mantel clock on top. Crop: `showroom.jpg 738,253,830,360`.
- **Price list: DIFFERENT.** The reference has a framed paper price list on the wall. The render has a chalkboard on an easel with white bars and a dark board with hooks on the wall. Neither reads as a price list. Crops: `showroom.jpg 188,220,240,390`, `showroom.jpg 75,178,120,322`.
- **Missing:** the sales counter with open coffin catalogues, an inkwell and a pen; the hat stand with a bowler; the mantel clock.

### Viewing parlour: about 60%

- **Open coffin on draped table: CLOSE.** The coffin is the right shape, open, with a white satin lining and pillow. Its pine is too orange and too evenly striped, with no handles visible, and the reference's is paler raw pine. The table is draped in black cloth to the floor with a white lace edge. The black drape is right; the white edging is an addition that reads a little like a tablecloth. Crops: `parlour.jpg 430,240,640,418`, drape `parlour.jpg 383,290,695,540`.
- **Mirror on the wall: CLOSE.** It is a mirror draped in black crepe with a swag and side tails, which is the right idea. The reflection is banded and posterised: stepped stripes of colour that look like a staircase drawn in a few flat tones. Its frame is thin and hard to see. Crop: `parlour.jpg 668,112,788,272`.
- **Framed wreath: CLOSE.** It is a laurel/hair wreath in a frame, the right object. The palette is inverted: a light wood frame and a white mat with a dark wreath, where the reference is a dark frame and dark ground with a pale gilt wreath. It is also small. Crop: `parlour.jpg 563,158,617,226`.
- **Ladder-back chairs: CLOSE.** There are three dark spindle-backs behind the coffin. They are seen only as tops and too dark to read as rush-seat chairs. The reference lines them along the wall. Crop: `parlour.jpg 505,235,640,300`.
- **Vase of dried flowers on a stand: CLOSE.** The reference stands it on a round table with a Bible. The render has a thin pedestal and no book. Crop: `parlour.jpg 470,190,505,250`.
- **Small table by the window: CLOSE.** There is a dark object on it but no oil lamp, and the lit lamp is a key prop in the reference. Crop: `parlour.jpg 393,240,435,290`.
- **Bench / pew (left): DIFFERENT.** It is a long grey-seated bench that isn't in the reference. Its flat grey seat reads as untextured. Crop: `parlour.jpg 195,300,360,540`.
- **Missing:** the wall clock and the oil lamp.

## 2. Not the props'

- Cellar walls: the walls are half vertical dark plank and half cartoon-outlined flagstone. The reference is rough whitewashed rubble stone, and it has no plank walls.
- Cellar floor: the floor is clean pale flagstone. The reference is packed dirt with a drain.
- Lighting: the cellar is lit a warm orange all over, with no dark corners. The reference has one lantern pool with cold falloff.
- Showroom: there are no dark window blinds, and the light is a pale haze. The interior plank walls are good.
- The parlour is a uniform yellow wash. The reference has a dim, cool room with a single warm lamp.
- A subtitle line crosses the bottom of `showroom.jpg`.

## 3. Five biggest prop differences (ranked)

1. **The black casket reads as a lacquered trunk, not cloth-covered.** It is glossy black with white stitch piping, dark invisible handles and a plain grey nameplate square. The reference's silver handles on the long side are missing. `showroom_coffins.jpg 60,215,405,540`
2. **The embalming table isn't metal and is oversized.** The top is matte grey and paneled, on a dark painted frame, not zinc on wooden trestles, and it fills the cellar. `embalming.jpg 365,295,745,540`
3. **The embalming room's signature props are missing or swapped.** There is no hanging lantern (a wall sconce instead), and no folded sheets on a bench or shelf. The bucket is not under the table. `embalming.jpg 0,0,960,540`
4. **The showroom is short of furniture.** It has no sales counter with catalogues, no hat stand and no framed price list (an easel chalkboard instead). The rolltop desk is out of the room. `showroom.jpg 60,170,420,400`
5. **The pump's hose reads as a thin wire lying loose, not a thick red rubber hose looped from the pump.** The pump itself is glossy copper and slightly oversized. `pump_close.jpg 285,195,565,345`
