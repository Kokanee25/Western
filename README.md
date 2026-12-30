# Salt Creek · The New Occidental

**Working branch** [chatgpt/occidental-lab](https://github.com/Kokanee25/Western/tree/chatgpt/occidental-lab) · [Gallery](docs/screenshots/occidental/README.md) · [Run the lab](tools/occidental/README.md) · [Main Street and Backyard](docs/screenshots/occidental/README.md#main-street-and-backyard) · [Canvas damage](docs/screenshots/occidental/README.md#canvas-damage) · [Bracket failure](docs/screenshots/occidental/README.md#bracket-failure) · [1080p awnings](docs/screenshots/occidental/README.md#saloon-awnings-at-1080p) · [Videos](docs/screenshots/occidental/README.md#play-the-clips)

This branch explores daylight, materials and physical detail on Salt Creek’s Main Street in Godot. The visual reference is [Backyard](https://github.com/RezAIT00/backyard). The period, buildings and characters belong to Salt Creek. The lab starts at `18877bb` and keeps the experiments behind launch options. Keep work on this branch unless the project owner asks to merge.

![Looking east past the New Occidental](docs/screenshots/occidental/afternoon-east.png)

## Resume in a new chat

Give the next session the branch link above and ask it to read this page, [the lab guide](tools/occidental/README.md) and the [art notes](docs/lanes/art.md). The Git history preserves each experiment. The [status log](docs/status/2026-12-26_onward.md) records measurements and limitations. The repository contains project files and notes. Chat history, credentials and personal game saves stay outside it.

* Focus on visual realism. Start with the [Main Street comparison](docs/screenshots/occidental/README.md#main-street-and-backyard). Use `python3 tools/occidental/lab.py play afternoon` to walk the block with reflected daylight, clearer glass and the new cottonwoods. Use `python3 tools/occidental/lab.py ground afternoon` to repeat both 1080p views.
* Run `python3 tools/occidental/lab.py ground canvas --damage` for six stills of a fall, four shots and a separate fire. Add `--motion` for the sequence.
* Use `canvas` for the interactive saloon awnings and `foothills` for the previous lighting and landscaping pass.
* The [balcony clip](docs/screenshots/occidental/README.md#canvas-fall-test) uses a three-bay cutaway. The same awnings are on the saloon in the playable valley. Sleep in a bed and reload in `canvas` mode to keep tears, bent frames and broken brackets. Run `python3 tools/occidental/lab.py stills canvas --corner` to reproduce the off-center fall.
* Inspect the 1080p [shopfront and foothills comparisons](docs/screenshots/occidental/README.md#foothills-and-afternoon-shade) before changing the look. Preserve the matched cameras and label any new comparison.

## Keep the next round recoverable

For each Salt Creek round, update the lab guide and status log with the launch command, what changed, what was tested and any remaining issues. Include the source, tests, new original captures and enough information to rebuild any downloadable viewer. Keep the existing archive intact. Verify the branch name before committing and push only `chatgpt/occidental-lab`. Compare the remote branch tip with the local commit and check that new media open from the remote copy. Leave `main` alone.

## Recover the work on another computer

For the playable project, start in an empty parent directory with Git, Python 3, Rust and Godot 4.7.2 available. On Linux run

```sh
git clone --single-branch --branch chatgpt/occidental-lab https://github.com/Kokanee25/Western.git Salt-Creek-Lab
cd Salt-Creek-Lab
bash tools/setup.sh
python3 tools/occidental/lab.py check canvas
python3 tools/occidental/lab.py play canvas
```

For the pictures, video and early experiments alone, this smaller checkout skips the game assets. It needs Git and Python 3.

```sh
git clone --depth=1 --filter=blob:none --sparse --single-branch --branch chatgpt/occidental-lab https://github.com/Kokanee25/Western.git Salt-Creek-Gallery
cd Salt-Creek-Gallery
git sparse-checkout set docs/screenshots/occidental tools/occidental
python3 tools/occidental/recover.py --out ../Salt-Creek-Downloads
```

The recovery tool checks all 42 downloads against their SHA-256 checksums. The latest frames are `Salt-Creek-Afternoon-East.png` and `Salt-Creek-Afternoon-Storefront.png`. The earlier pair is `Salt-Creek-Main-Street-East.png` and `Salt-Creek-Storefront.png`. Find the awning stills in `Salt-Creek-Canvas-Damage-1080p.zip` with matching MP4 and WebM files alongside it. The corner study has its own MP4, WebM and `Salt-Creek-Corner-1080p.zip`. Find the three earlier MP4s in `Salt-Creek-Videos.zip`. The five saloon views are in `Salt-Creek-Canvas-1080p.zip`. Omit `--out` for verification alone. Choose a new output folder each time. Open `Salt-Creek-Foothills.html` locally to compare both passes offline.

The [offline folder](docs/screenshots/occidental/offline) contains 18 comparison pages with shared PNGs. Keep the gallery folders together or use the recovery tool to make self-contained copies. The two original patches are historical experiments against `18877bb`. The daylight patch includes the generated concept image and an earlier default grade. The lab uses an optional daylight grade. Applying either patch over this branch can conflict with later work.
