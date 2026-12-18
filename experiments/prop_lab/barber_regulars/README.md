# The regulars · Barber & Bathhouse

![Three regulars](previews/marble_0.68m.jpg)

[Full case](previews/case_2m.jpg) · [Shelf detail](previews/shelf_1m.jpg) · [Two mugs in use](previews/at_work_2m.jpg) · [Local interactive review](Review.html)

Sixteen proposed customers. Four unassigned spaces. The shelf view shows the whole set at rest. In the working view, Tuttle and Colby have their mugs on the marble, leaving slots 6 and 10 empty. The paintings, places and soap amounts are art direction, not established story events.

## For Claude

Review-only extension of the existing blank mug. No changes to game files, no collision, no shatter logic and no automatic placement. Keep a single instance of the library for the shop. Use the owner ID to move a mug between the shelf and counter. Give the node a new parent when moving it so a second copy never appears on the shelf.

```gdscript
# Run after moving the resource folder outside the prop lab's .gdignore.
var mugs = load("res://my_mugs/regulars.gd").new()
if mugs.load_set("res://my_mugs") == OK:
    var cup = mugs.make_mug("depot_agent")
    mug_case.add_child(cup)
    cup.position = mugs.shelf_point("depot_agent")
```

The helper reads the raw GLB and JSON. Include both as source files if using this route in an export. The standard Godot importer on its own shows the master, O. Tuttle. For a standalone UV-baked GLB without the helper, run `python export_owner.py claude` or `python export_owner.py all`. The optional individual exports embed the same maps. Use the library to share resources at runtime.

## Model

* 0.0960 m wide, 0.0900 m high, 0.1358 m overall depth including handle. Floor origin under the bowl, +Y up and +Z at the lettering. Handles face the back of the case.
* 1,484 triangles per mug, LOD0 only. One material, 1024² sRGB albedo and 1024² linear ORM. No normal map. Packed Blender master. Each owner uses the same 1,264-triangle cup topology and a 220-triangle soap mesh. The Godot helper caches a cup mesh per UV selection. The cake scales about its base.
* The fronts occupy 16 tiles measuring 256 × 168 px. Change just the 32 front quads by the offset (column × 256, row × 168) in pixel coordinates from top left. The rest of the atlas is common. Slot numbers start at the top left. Slot centres are 138 mm apart horizontally and 159 mm vertically.
* The twelve standard views use Tuttle at 1, 3 and 10 m with framing adjusted. Each other owner has a separate 1 m portrait.
* For name changes edit the lettering field and name in regulars.json. Run `python source/paint.py` with NumPy, SciPy and Pillow. It writes a fresh PNG pair to repaint/. Relink both in the Blender master and re-export to refresh embedded maps. Lettering is custom-drawn with capital A–Z, É, spaces and stops. Proof longer names on the bowl.

## Reference and interpretation

Names, IDs and character habits come from [Salt Creek's proposed roster](https://github.com/Kokanee25/Western/blob/954b3d883f03c964a1da4cb164a87d0980355bb1/docs/story/people.json). The set uses named adult men. The roster marks names as provisional. No name was invented for the unnamed sheriff or doctor.

[Kochs, 1884, p. 58 in this scan](https://archive.org/details/pricelistbarbers00koch) supplies gold names opposite the handle. [Kochs, 1888, pp. 116–126](https://archive.org/details/illustratedcatal03koch/page/116/mode/2up) documents bands, flowers and trade designs. The catalogue dates are later than 1882. The curved ribbons, colours, individual motifs and wear are original interpretations. The pocket watch is painted at 10:13, a four-minute joke against the 10:09 clock in the study. The little watch is not connected to town time.

The historical catalogues are public domain and used for reference only. Original Salt Creek cup, scenes, lettering and procedural artwork. No third-party assets, stamps, fonts or scans are embedded.

## Places and pictures

| Slot | Proposed customer | Story ID | Motif |
|---:|---|---|---|
| 1 | [Amos Pratt Hollis](previews/storekeeper_1m.jpg) | `storekeeper` | A paper parcel tied with shop twine. |
| 2 | [Jens Petersen](previews/baker_1m.jpg) | `baker` | A pretzel and wheat ears for the early baker. |
| 3 | [Claude Bérubé](previews/claude_1m.jpg) | `claude` | A quill and inkwell for the Clarion editor. Both accents in his name belong there. |
| 5 | [Enoch Hadley](previews/churchman_1m.jpg) | `churchman` | An open book with a ribbon and a small gilt cross. |
| 6 | [Orrin Tuttle](previews/depot_agent_1m.jpg) | `depot_agent` | The agent who corrects the time by four minutes. His watch reads 10:13 when the review clock reads 10:09. |
| 7 | [Lemuel Stiles](previews/fiddler_1m.jpg) | `fiddler` | Fiddle and bow for the saloon player who keeps time with his heel. |
| 8 | [Jonas Pratt](previews/wagonwright_1m.jpg) | `wagonwright` | A spoked wheel and iron tyre for Pratt. |
| 9 | [Anselmo Gallegos](previews/rancher_1m.jpg) | `rancher` | A horned ram for the sheep on the ranch south of town. |
| 10 | [Phineas Colby](previews/undertaker_1m.jpg) | `undertaker` | A carpenter’s plane and folding rule. Colby is already measuring his customer. |
| 11 | [Lyman Peck](previews/townsman_1m.jpg) | `townsman` | Two birds exchanging news on the bench. Peck spends his days along Main Street. |
| 12 | [Eben Stroud](previews/smith_1m.jpg) | `smith` | An anvil and hammer for the smith who dresses the drills. |
| 14 | [Augustus Vogel](previews/pianist_1m.jpg) | `pianist` | The saloon upright, with a row of keys wiped clean. |
| 15 | [Gottlieb Kern](previews/butcher_1m.jpg) | `butcher` | A broad cleaver and sharpening steel for Kern. |
| 16 | [Leander Coe](previews/assayer_1m.jpg) | `assayer` | An assay balance for weighing the beads of precious metal. |
| 17 | [Jory Trembath](previews/miner_1m.jpg) | `miner` | Crossed picks and a candle for the silver mine. |
| 19 | [Hiram Yount](previews/liveryman_1m.jpg) | `liveryman` | A horseshoe for a man who checks the horse before greeting its rider. |
