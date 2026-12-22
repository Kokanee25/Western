# Main Street's dressing: the views and the ways (#2150)

The research is `docs/briefs/main-street-1882.md`. The plan is `tools/props/building_plans/main-street.json`, which
writes `docs/briefs/buildings/main-street-plan.md` and `-chatgpt.md`. The placing is in `config/valley_street.json`.

- **`render_valley.gd`** draws the street's five views (`VIEWS`: both ends, both walks, the far end) at noon and
  golden hour, from the game's main scene with the whole valley built.
  - `--cpu` adds the render CPU and the memory for each view (`cpu.txt`).
  - `--street=JSON` lays another dressing in for the run. `before_street.json` is main's copy from before #2150.
  - It runs on the GPU runner: `python3 tools/gpu_render.py run experiments/prop_lab/main_street/request.txt`
    (one pod draws the before and the after).
  - In a 15 GB sandbox lavapipe can't draw the valley. It was killed at 14.2 GB even in a region with no folk.
- **`shots.sh` with `views.txt`** gives the same views through the dev bridge, for a box with the memory (~15 GB
  or more).
- **`dump_ways.gd`** writes JSON of everything the dressing keeps clear of:
  - the town links, the folk's spots and RideThere's stands
  - what it put down and what it left out
  - what settled loose
  - Use it to find a free place before you edit `valley_street.json`.
  - Then run `tests/test_valley_street_dressing.gd` and `tests/test_valley_town.gd`. The walk test's planks probe
    sits 2 m east of each door, 2.1 m out, on a foot's width (6 cm).

## The traps

- A walk's wall side is all town links (door to door, door to the end flights, 0.6 m out). Goods go only at its
  street edge (out about -1.9 to -2.1).
- Most of that edge belongs to the folk's spots and their ways to the nearest places.
- A walk's end link runs across the vacant lot's front (the wagonwright's east foot to the lot's passage mouth),
  so the lot's lumber stands 2.5 m back.
- The passages' links to the rear lane fall outside the dressing's town box, so they aren't checked. Keep off a
  passage's line (its lot's middle) by hand.
- A prop on uneven ground off the walk (the undertaker's yard) can settle loose. The rest test counts it.
