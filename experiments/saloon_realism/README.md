# The New Occidental · Realism 07–09

**[Shelves and mirrors · Waiting for Sean](STOCK-09.md)** · Open `build/stock09-a/index.html` locally. Choose **Compare** at dusk, then **Window** for the reflected street. The viewer separates changes to the 80 shelf bottles from the mirror treatment. [Measurements](passes/stock-measurements.json) and [clearances](passes/stock-geometry.json) cover the isolated service set.

**[New bar and bottles](BAR-09.md)** · Open `build/bar09-c/index.html` locally. Start at dusk and select **Compare**. Use **Bar front** to inspect the brass rail and raised panels. Try **Shelf** with **Isolate bottles** to see the glass and labels against the same woodwork.

**[Realism 07–09 · Waiting for Sean](REALISM-07-09.md)** · Open `build/realism79-b/index.html` locally. Compare the four matched views, then switch to Motion. The [fixed measurements](passes/local79.json) cover the service study. The full-saloon run is pending publication approval. The approval to begin 07–09 supersedes the older 06 stop.

## Earlier reviews

**[Service counter · Realism 05](SERVICE-05.md)** · Open `build/service05.html` locally to compare polished brass, worn brass, reflected light and extinction. The four-second camera move approaches the near lamp. Full-room and character movement checks remain open.

**[Lamp revision · Realism 05](LAMPS-05.md)** · Compare the polished and worn finishes at `build/counter05/index.html` locally. The wall, hanging and counter lamp tests are in `build/lamps05-pressed/index.html`. The older run below still shows the original lamps.

**[Realism 06](REALISM-03-06.md)** · [Ten matched cameras](REALISM-03-06.md#matched-valley-views) · [All 60 Godot stills](https://github.com/Kokanee25/Western/tree/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36) · [Checks and limits](REALISM-03-06.md#checks-and-limits)

Start at the card table at 16:00. Compare the [original](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/base/near_table_16h.jpg), [new materials](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/furniture/near_table_16h.jpg) and [dealt game](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/dressed/near_table_16h.jpg). Then compare the 21:30 service counter [before](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/base/service_21.5h.jpg) and [after](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/dressed/service_21.5h.jpg). The local viewer is `build/realism36-review/index.html`.

## Approved Realism 02 lighting

Use Balanced at night, Wick at dusk and unchanged daylight for the matched views. The images below are from [Realism 02](REALISM-02.md). [All seven lighting comparisons](REALISM-02.md#matched-views) · [Measurements](review557/verified-gpu.json) · [Offline viewer](REALISM-02.md#offline-comparison)

| Under the stairs · 21:30 | Balanced · 21:30 |
|---|---|
| ![Settled copy](review557/base-bar_room_tables_21.5h.jpg) | ![Balanced](review557/balanced-bar_room_tables_21.5h.jpg) |

| Under the stairs · 16:00 | Balanced · 16:00 |
|---|---|
| ![Settled copy](review557/base-bar_room_tables_16h.jpg) | ![Balanced](review557/balanced-bar_room_tables_16h.jpg) |

## Frozen Realism 01 reference

**[Realism 01 verification](REALISM-01.md)** · [Codex handoff](HANDOFF.md) · [All 59 frames](VIEWS.md) · [Original GPU report](archive/report.json)

**Realism 01 baseline** · [Fresh T1 pairs](REALISM-01.md#matched-t1-views) · [Both tours and walkthroughs](REALISM-01.md#motion-review) · [Verification](REALISM-01.md#verification-and-limits)

| Control · 21:30 | Mounted copy · 21:30 |
|---|---|
| ![T1 control](review548/control-bar_room_tables_21.5h.jpg) | ![T1 copy](review548/copy-bar_room_tables_21.5h.jpg) |

The full pair closely matched across 59 cameras. The quick noon control showed black patches that disappeared on the full pass. The repeat in run 557 did not reproduce those patches. The cause and character contact checks remain open.

## Earlier lighting references · run 523

![Narrow view toward the stage, with a silhouetted fiddle player on the left and the back bar beyond the tables](archive/bar_room_tables_21.5h.jpg)

**Under the stairs, 9:30 p.m.** This is Sean's lead angle. Keep the fiddler in silhouette, the dark arch of the stairs and the line of light behind the bar. The nearest table almost disappears into the floor. The first lighting experiment should reveal the edge of the tabletop and the hands of the card players while keeping the violinist distinct from the curtain.

## Where the light changes

| Entering at noon | Entering at 5:36 p.m. | Entering at 9:30 p.m. |
|---|---|---|
| ![Noon](archive/bar_room_from_door_12h.jpg) | ![Late afternoon](archive/bar_room_from_door_17.6h.jpg) | ![Night](archive/bar_room_from_door_21.5h.jpg) |
| Check the timber and floor grain. | The stage loses its folds and the room turns pale. | Keep the path to the bar readable. |

| Behind the bar | Upstairs card room | Gallery looking down |
|---|---|---|
| ![Bar](archive/bar_room_bar_21.5h.jpg) | ![Wheel](archive/card_room_table_21.5h.jpg) | ![Gallery](archive/gallery_down_21.5h.jpg) |
| Check skin tones beside the lamp. | Keep the lamp from flattening the wall grain. | Preserve the separation between levels. |

## What we have measured

The archived under-stairs frame has 75.5% of its sampled area below the camera audit's dark threshold. From the door the median brightness rises from 22.5 at noon to 48.3 in late afternoon, then falls to 6.6 at night. The bright curtains can lose visible detail even though the report rounds the clipped fraction to zero. Changing global exposure to fix one angle risks making the others worse. Test the stage lights and local bounce separately.

## Where these pictures came from

[Existing GPU run 523](https://github.com/Kokanee25/Western/actions/runs/51518309201) captured these frames on an RTX A4000 on December 24, 2026. The 960 × 540 JPEGs are previews of 1280 × 720 captures. The report was measured before preview compression. [Source commit](https://github.com/Kokanee25/Western/commit/df5a6ea23c681055166cdca2160114585936bc21) and [lab starting point](https://github.com/Kokanee25/Western/commit/a1d30e6299960758b4546c2076e21e88f6876d8b) share the building file, lighting plan and capture script. They differ elsewhere, including the town population configuration. Some lights in Sean's montage differ from this run.

For a portable offline gallery run `python3 experiments/saloon_realism/lab.py reference --out build/realism01/reference` from the repository root and open its `index.html`. Use a new folder each time.
