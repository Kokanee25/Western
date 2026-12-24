# `try brawl`: ChatGPT's brawl on the game's men (#2141)

Made by ChatGPT for Sean (the private Studio's `experiment/brawling`, `BRAWLING.md` and `Brawling/project/`
through Brawl 08D; the grip chain `experiment/grip32-handoff` to `grip38-chain`; the fight reactions on
`chatgpt/active-ragdoll-falls`); ported by Claude. Off unless `Try.on(&"brawl")` (the options' "Try" box,
the bridge's `try brawl on`, `-- --try=brawl`, or a build's `try.cfg`). Off, nothing here is made: the
player's shove, the carry and the town's fist fight are the game's as they were.

## What it is

ChatGPT's lab was choreography: two posed skeletons on one fixed lane per place (occidental08 the gallery
rail, stair08 the open stair, window08 the side sash, corner08 the wall pin, rush07 the open floor), every
speed a hand-written curve, the room moved under them, no physics. What ports is its **rules and numbers**
(`brawl.json`, each with the lab file it came from). The bodies are the game's: a standing man stays the
game's posed HumanBody, held an arm's length in front of you and walked by your drive (`HumanBody._slide`:
walls stop him); a throw or a place's "over" puts him off his feet as the game's ragdoll (`go_limp`), and
what he hits breaks by the building's own code (Structure.break_member, BodyImpacts, WoodFracture).

| File | What | From the lab |
| --- | --- | --- |
| `try_brawl.gd` (`TryBrawl`) | On the player ("Brawl"): fists up, the punches, the grab and hold, the drive, the pin, the throw; the men in it; the room's lines | `occidental08`, `corner08/pin.gd`, `rush07`, the grip chain |
| `arms.gd` (`TryBrawlArms`) | Your two fists and the lapel grip, drawn with the game's `HeldHand` (ChatGPT's rig with `try fps` on) | Brawl 08's arm poses |
| `foe.gd` (`TryBrawlFoe`) | The man you're fighting: off his brain while it lasts; fights it by his nerve, temper, drink and strength (breaks a hold, swings, covers, backs off, grabs you) | `grip35`-`grip38`: the hold's contest |
| `react.gd` (`TryBrawlReact`) | His head and chest going back from a blow (BRW-10's peak angles as `pose_offsets`), his swing (`reach_to`) | `active-ragdoll-falls` BRW-10 |
| `place.gd` (`TryBrawlPlace`) | What's at his back (the game's colliders: a wall, the bar, a rail, a window, a table, a stair's head) and what it does at your speed | each place's lab |
| `brawl.json`, `lines.json` | The numbers; the lines (PROPOSED, through Speech.say) | |

Left in the Studio: the lab's lanes and room rigs, its stub player and keys, its private T1 arms and sack
coat, every clip.

## The buttons (no new bindings: the game's own actions)

| | Keyboard and mouse | Controller |
| --- | --- | --- |
| Fists up | holster (H), hands empty, a man in front | holster (Back held) |
| Right / left punch (tap jab, hold haymaker) | left / right mouse (`fire` / `aim`) | right / left trigger |
| Take his lapels | both mouse buttons | both triggers |
| Drive / drag / steer him | W / S / A, D | left stick |
| Throw him (moving) or shove him off (still) | Space or V | A or LB |
| Cover | Ctrl held, or C | B |
| Break his hold on you | both mouse buttons | both triggers |

## The interface

**The game calls in:** `Player._arm` → `TryBrawl.fit(player)` and `Try.listen(TryBrawl.on_switch)`;
`Player` reads `brawl.owns_jump()`, `brawl.holding()` (PlayerGiveWay stands down) and `brawl.pace(wish)`;
`PlayerShove` reads `brawl.owns_shove()`; `PlayerArmSwing.empty_handed()` reads `brawl.hands_up()`;
`TownTrouble.punch` → `TryBrawl.town_punch(...)` and `TownTrouble._at_harlan` → `TryBrawl.town_at_harlan(...)`
when the switch is on (the town's fist fight on the brawl's blow and its man's swing, never both).

**It calls in the game:** HumanBody (`take_blow`, `take_push`, `go_limp`, `brace`, `reach_to`, `pose_offsets`,
`face`, `_slide`, `_snap_to_ground`, `_blocker`, `gait`, `move_speed`, `_moved_this_tick`, `_body_mass`,
`physiology`), `CivilianBrain.held`, ValleyFolk's state (`called` while he's the brawl's, back to `in`),
`TownTrouble.mind_of`, `TownHappenings.tie`/`is_free` (a friend joins in), `PlayerShove.wants`,
`HeldHand`, `Structure.break_member`, `Speech.say` (every line, tier VIOLENCE, with its needs),
`Events.deed` (`hit_fist`, `shove`) and `Events.noise`, `GameAudio.play`, `Try.on`.

**It never touches:** Controls (no binding of its own), the gun, the wounds' rules (a punch is the game's
`take_blow`), the law (the deeds are the game's own), Kett and No Justice (#2098), Joe (never the brawl's),
a scene's men (`SceneHold`), the save.

## The long run's changes (#2206, 2026-12-23: the port's own numbers, none of the lab's)

Played and measured through the bridge (`lr_fight MAN STYLE`, experiments/long_run; the figures and what's
left for hands on a controller are in `docs/playtests/long-run/brawl.md`):

- **A fight ends.** A man who has stopped fighting and is let be steps off (`foe.let_be_s`), a wall at his back
  or not (`back_s`). A man still fighting who lands `point_blows` on you unanswered, or swings at your guard
  for `point_s`, has made his point (the line `point`) and leaves it. Before, a fight you stopped fighting
  went on for as long as you stood there: forty blows a minute from two men.
- **Your reach** (`punch.reach_m`) is 0.95 from your eyes, not 0.75: a man stands at his own reach (1.05
  between your middles), and the counter after a block whiffed four times in six.
- **A wound haymaker can be read.** A man still fighting, not mid-swing, gets his arms up for it by his nerve
  (`reads_hay` + `reads_nerve` x nerve, once a wind; half that staggered). Before, a jab and a full haymaker
  put every man in the room on the floor in 1.7 s.
- **What to press** is on the screen once a fight (`TryBrawl.HINT`).

## You, put on the floor (#2231, 2026-12-24: Sean's call; the port's own rule, none of the lab's)

- **His blows on your head add up** (`floor` in `brawl.json`: `hit_by` -> `_head_takes`), ebbing; one on your guard is
  none; no single blow knocks you cold (`blow_most_j`). Told as it nears (`HEAD_GOING`), down at `down_j`: four in a
  row at the least, so one man making his point (`foe.point_blows`, three) leaves you standing. He and his friend
  don't, nor does a fight you keep up with your guard down.
- **Down** (`_put_down`): the fight's over for every man in it; he takes a share of your purse by his duty
  (`TownMoney.from_harlan`: it's in his pocket); the town's news has it (`TownNews.happen`, `laid_out` or
  `laid_out_robbed`, you as `whom`), held by those who saw; the man himself
  holds a version of his own that names nobody, so gossip never tells him of his own deed.
- **You come round** half an hour on (`PlayerWounds.floor_wake`), out on the walk if it was in the saloon's room with
  the barkeep there to have you put out, else where you fell. A wound no doctor's seen still takes you to him.
- **The next evening** the room says so: `SaloonRoom._hail_beaten` (`room.beaten`, `beaten_s` in valley_folk.json; the
  man who did it first, once a town day), and in passing `harlan.beaten` (`TownBarks`: `laid_out`, `laid_you_out`).
- **It calls** for this: `PlayerWounds.floor_wake`, `PlayerPurse.pay`, `TownMoney.from_harlan`, `TownNews.happen`,
  `ValleyFolk.room`/`places`. Lines PROPOSED (`news.happen.laid_out*`, docs/scripts/town.json).

## How ChatGPT updates it

1. ChatGPT works on a `chatgpt/brawl-<n>` branch and edits only this folder (docs/briefs/chatgpt-assets.md's
   hand-over rule); a new number goes in `brawl.json` with its lab file.
2. A Claude session (Sonnet is enough): `git diff origin/main..chatgpt/brawl-<n> -- src/try/brawl`;
   anything outside the folder is refused or ported by hand.
3. Tests off and on: `godot --headless --fixed-fps 60 -s res://tests/run_tests.gd --
   --files=test_try.gd,test_try_brawl.gd,test_try_brawl_saloon.gd,test_kick_shove.gd,test_town_trouble.gd`.
4. Review: the feel in Sean's build (saloon B's bar at night), the budgets (`tools/perf_bench.gd` `brawl`),
   the rules above; then a normal PR.
