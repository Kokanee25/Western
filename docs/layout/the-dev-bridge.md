## The dev bridge

**The dev bridge** (`src/debug/dev_bridge.gd`, `tools/bridge.py`): drive the running game from a
session or a script. Only in a debug build started with `-- --dev-bridge` (never in an export);
listens on 127.0.0.1:8737; one command a line, one JSON line back, in order (a command that takes
game time answers when it's done). It lives under the root and outlives every reload (a retry, Backspace,
a load, `world`; #1865): connections stay open, `ping` between scenes answers `loading`, other commands
wait for the new scene (`rebind`). A headless run's window is sized to `--resolution` (960x540), so
`read screen` lays text out as a player's screen would (the stub's 64 px dropped centred cards). `python3 tools/bridge.py start` runs the game under xvfb with
the Vulkan renderer so screenshots work (`--size=960x540`, `--headless` for no drawing, `--fps=N`
for a fixed step, `--movie=OUT.avi` records it all with sound through Godot's Movie Maker, 30 fps on game
time; its log in `build/bridge/godot.log`); `stop` quits it; `run FILE` does start, the
file's commands, stop. `help` lists the commands: `screenshot PATH`, `camera X Y Z TX TY TZ [FOV]`
(a free camera; `camera player` back), `goto X Y Z [YAW]|PLACE`, `look X Y Z|PERSON [PART]|PLACE` (at a
person: `in_the_way`, `a_ball_goes_through`, `from_the_barrel`, `clear_to`), `turn DEG [PITCH]`, `walk X Z|PLACE|PERSON [run]` (routes round
buildings to a place; lets go in time to stop there, answers once stopped), `press
ACTION [S]` (`why` when it does nothing), `hold`/`release`, `tend [PERSON] [S]` (press a man's wound: crouch, look at it, hold E; #1095), `weapon revolver|shotgun|dynamite|none`, `shoot [N]`, `wait S`,
`time H`, `clock SCALE|off`, `wear_debug N` (the buildings' wear layers in false colour, #1631: 0 off, 1 all), `smoke [X Y Z]` (each burning building's smoke field, or how thick
it is at a point), `set`/`get ADDRESS` (a look value: `settings.mosaic`,
`global.min_square_px`, `env.glow_intensity`, `day.exposure_night`, `hour`; `LookPreset`), `preset
FILE`, `spawn outlaw|townsman X Y Z`, `fall X Y Z [SPEED] [YAW]` (a limp man thrown down there, #1921), `cracks X Y Z [R]` (the wood there cracked, split, its dress torn; the card tables near, #1954), `gang`, `fight [NAME]`, `dynamite X Y Z [FUSE]`, `ignite [X Y
Z]`, `read frame|player|people|look|places|counts|all` (people: `arrested` following|waiting), `read screen [N]` (only what a player can read now, ScreenText: each card, prompt, subtitle, HUD line with how long it's been up; words in the world in view; the last N gone with `up_s`, `short`, `overlapped`), `pause [on|off]` (the tree stood still; `read screen`'s clock stops), `events [N]`, `world [town|valley]` (which world; with a name it answers and the scene reloads in
that world, and `bridge.py` waits for the new bridge and goes on), `story [clear]` (the story's facts,
StoryState), `nod`/`shake` (your head, by the view: HeadGesture), `glove MAN [toss_to X Y Z]` (a Studio man
takes off a long glove: GloveAct; again while he's at it: its phase), `quit`. Facing is degrees
from north (−Z, the livery's side of the street; the saloon's is +Z), east +X. Example:

```sh
python3 tools/bridge.py start --size=960x540
python3 tools/bridge.py "time 17.6" "goto street_east" "look saloon_porch" "screenshot /tmp/a.png" \
    "gang" "wait 20" "fight" "weapon revolver" "look brody" "shoot 2" "wait 3" "events 20" "read people"
python3 tools/bridge.py stop
```

**A lab's own commands** (`src/debug/bridge_lab.gd`, `docs/briefs/labs.md`): a lab folder
`experiments/<lab>/` may hold a `bridge.gd` extending `BridgeLab`, with its commands in a `HELP`
constant (name -> help line) and a `_cmd_<name>(a: Array) -> Dictionary` for each (it may await
`seconds(S)`; `player`, `street`, `person(ID)`, `log_event`, `vec`, `arr` come from the bridge).
The bridge loads every lab's file at start (folders in name order), lists them in `help` (with
`labs`: each lab's commands, or what was refused) and refuses a name the bridge or an earlier lab
already has. Labs never edit `dev_bridge.gd`. Test fixtures: `tests/labs/`. Labs with commands:
`blast_freeze` (`bf_blast`, `bf_frames`: a stick in the burning spec saloon, every frame timed; its
README), `coach_heist` (`ch_build`, `ch_release`, `ch_read`, `ch_clear`: the heist's site built beside you; its README), `breakage_lab` (`breakage`, `breakage_list`, `breakage_aim`; its README), `perception_lab`
(`perception`, `perception_list`, `perception_probe`, `perception_known`: what a man knows right
now, in any game; its README), `sound_lab` (`sound`, `sound_list`, `sound_find`,
`sound_inventory`; its README: run under `--write-movie`, so the mix runs on game time); `long_run` (#2206: `lr_evening`, an evening of free roam at a glance; `lr_eval EXPR`, a value read from the running game, for finding out why; `lr_badge`, the deputy's badge on you: the bridge runs with the missions off; `lr_table TO [EVERY_MIN]` (#2238), the clock run to hour TO with a row each ten minutes: who's on the street, who's in the saloon, what was said and what happened; `lr_fight MAN STYLE`, a fist fight played by its buttons and measured, `docs/playtests/long-run/brawl.md`); `gun_lab` (`gun_fp`,
`gun_men`, `gun_grip`, `gun_framing`, `gun_handling`; its README); the gunfight lab (`experiments/gunfight_lab/`, its README; roadmap 3.0): `gf_fight` (one fight,
scripted player, its record; `opening=shoot`: you fire first on men at their drink), `gf_cover`,
`gf_coverwhy`, `gf_bodies`, `gf_lineup`, `gf_map`, `gf_ways` (the spec saloon's places walked),
`gf_what`, `gf_play`/`gf_result` (a played fight for the playtest agent), `gf_postcam` (the camera on a man at a post, `film_posts.sh`), `gf_climbcam` (on a man going up to the
galleries, `film_posts.sh ... climb`); `run.py` runs the matrix
a game a fight, `analyse.py` makes the tables, `quits.py` how they quit, `sheet.py` the contact
sheet; the `spec_*` arenas are in the building lab's saloon (`spec_saloon.gd`: built if it isn't,
its places joined to the town's); `play.gd` (added by `main.gd` when the folder's there) lets you
play it: Y the next setup in the new saloon, X again, Z the next variant, runs to
`user://gunfight_runs/` (`PLAYTEST.md`).

**Live on the GPU pod** (#1853, the mission critic): `python3 tools/pod_play.py start NAME [--start=opening|found|packed|door|evening] [--max=40]`
pushes `requests/render/play-NAME.txt` (`@live`); render.yml builds the game, takes a pod and runs it there with the
bridge on the pod's 127.0.0.1:8737, reached only through the runner's SSH tunnel (the job's own key). Turns go
over a branch `claude/play-NAME` (`tools/gpu/play_channel.py`: the session writes `in/NNNN.txt`, the runner
`out/`): `pod_play.py turn NAME [--blind] "CMD"...` runs them with the game going, then a screenshot and `read
screen`, then `pause on` till the next turn. `@restart START` starts it again from `tools/play_starts/START.txt`
(driven, not a save: saves don't hold an act half played); `end NAME`, or idle/max minutes, ends it and terminates
the pod; the record goes to `gpu-renders/play-NAME/`. For the valley's story add `--game-args=--world=valley,--missions`. The relay: `tools/gpu/live_relay.py`.
