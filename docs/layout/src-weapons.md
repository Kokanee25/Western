## src/weapons

- `src/weapons/` — `WeaponViewmodel` (what every gun in hand shares: tuck, shot line, camera;
  its wander is `Sway`, shared with the gang's `GunHand`),
  `RevolverViewmodel` + `RevolverState`/`ColtModel`, `ShotgunViewmodel` + `ShotgunState`/
  `ShotgunModel` (`config/shotgun.tres`). `Player.weapons`/`weapon`/`select_weapon()` switch them.
  **No random cone on your shot** (#1443): the ball goes along your line of sight turned by the sway and
  kick, nothing else; a hurt or flinching hold (`_wobble`) is the sway's shake (`PlayerTuning.wobble_shake`).
  **The Colt's trigger** (#1443): a squeeze that can't drop the hammer is a dead trigger (`dead_trigger`,
  `dead_pulls`, a small high click `Sound_dead_trigger`, the hand's start `DEAD_START`); one made within
  `RevolverTuning.trigger_buffer` of the gun being ready is kept (`_kept_press`); a ready gun's ball leaves
  the next physics tick. Holstered cocked, the hammer's let down. The comfort settings scale the camera's
  kick and the drawn sway only; `comfort_held_back()` puts the held-back part on the shot's line.
  The gun lab (`experiments/gun_lab/`, its README) draws and measures them: first person, in each
  Studio man's hands, the handling numbers; its baseline's list of what's wrong is what it fixes from.
  The hands holding them are `HeldHand`s: Sean's skinned, painted arm cut from his Studio model
  (`HeldHand.source`, cached) with his finger bones as pivots. **Harlan's first-person hands** (#914,
  option 2 of #896): where the private `assets/people/private/harlan_fp.glb` is (git-ignored, #692;
  built by `tools/characters/fetch_fp_hands.sh` from the Studio's MetaHuman with `tools/blender/fp_arms.py`:
  hands cut at the wrist and decimated to 4k triangles, a linen cuff and a wool coat sleeve with
  grime in vertex colours), `source()` cuts those instead (`PRIVATE_ARMS`; `--painted-arms` or
  `use_private = false` for the old), his finger frames made the painted men's (`_canonical_fingers`,
  his rest curl taken off), no upper arm: the forearm runs to `FP_ELBOW_DROP` below the shoulder, out
  of view. His holds and poses are data, `config/fp_holds.json`, read by `HeldHand.hold(key, painted)`
  (the Colt's grip, trigger, thumbs, `colt.hip`/`aim`/`loading`; the rifle's left hand, `eye_relief`).
  CI's export job builds the file into the Windows and Linux builds (not the web's) when the
  `STUDIO_TOKEN` secret is set. The poses are fitted by the lab's
  `views.gd --fit` (each joint closed until its finger touches the wood) and baked as constants
  (`HandModel`, `ShotgunViewmodel.R_*`/`L_*`); the arms drawn in `held_arm_skin.png`
  (`blender/arm_blender.py`). The guns' shapes are code's; where `assets/weapons/<gun>.glb` is (the
  lab's `blender/guns_blender.py`: bevelled, the side painting baked) each part takes its Blender mesh
  (`GunParts.blender_meshes`), else factory paintings (`GunParts._painted`). Next: a rig posed by eye
  (`docs/briefs/viewmodel-rig.md`) in place of the fitted hold.
  **The Colt in your hand** (#1014) is `ColtModel`: the gun lab's approved SAA (`assets/weapons/colt_saa.glb`,
  `colt_saa_rig.json`, its baked albedo/ORM), each moving part on its pivot (`hammer(deg)` with the bolt and
  trigger following, `cylinder`, `gate_turn`, `gate`, `ejector`, `show_chambers`), the fixed parts joined into
  one mesh at load; its origin shifted to RevolverModel's (`OFFSET`). The men in town keep `RevolverModel`
  (5.7k triangles; the Colt is 96k). The aimed pose comes from its sight markers (`_aim_pose`,
  `AIM_RELIEF`); the trigger finger lies along the frame until you aim or fire (`HandModel.set_trigger`'s
  `off`, hold `colt.index_off`); the hand's place on it is `colt.hand`. **The viewmodel's own field of view**
  (`WeaponViewmodel.view_fov`, the Colt and the Winchester 54°): the world's camera draws the gun scaled
  across the view about the eye (`view_scale`, `_set_view`), exactly as a 54° camera would, with no second
  pass. A cut-off forearm's elbow point is per hand (`HeldHand.elbow_drop`; the rifle's left, aimed,
  `win73.l_elbow_aim`). Posing by eye: `experiments/viewmodel_rig/game_views.gd` (the game's viewmodels on a
  plain stage, a pose in seconds, `--variants` for holds side by side).
  `MuzzleFlash` (#1019) is the flash you see at the held gun's muzzle (a child of its Muzzle marker, on
  the held layer: a star facing you, two crossed flames, a warm light), stepped in game time by the
  viewmodel; the world's light still goes off (`ImpactEffects.muzzle_flash(..., false)`: your own gun
  drops the world's puff, #1031). The steel in hand (#1031): the held albedo and ORM (`held_grade.py`,
  `--orm`), `GunParts.HELD_METALLIC`, and `WeaponViewmodel`'s glint (a small light by the eye on the held
  layer). **The worn look** (#1557): the held Colt's maps are a worn gun's bake
  (`experiments/gun_lab/saa/saa_paint.py --worn=assets/weapons`: albedo, ORM with the occlusion in red, a
  normal map; `ColtModel.HELD_WORN` through `GunParts.held_albedo(root, swaps, worn)`); the fill and glint are
  whispers (`FILL_ENERGY`, `GLINT_ENERGY`) so the scene lights the gun; the sleeve's cloth is
  `held_cloth.gdshader`, its loose end swung by `SleeveSway` (a spring on the arm's movement: `amount`,
  `stiffness`, `damping`, `follow`, `limit`, `hang`); skin `HeldHand.SKIN_SCATTER`, `SKIN_TINT`. The right hand's middle, ring and little fingers on the grip are `colt.grip_curl` (each [knuckle, middle, last, sideways]; `HandModel._grasp_grip`). Aimed, each gun turns about its front sight (`colt.aim_turn`, `win73.aim_turn`);
  the Colt's reload (#1455, brief `docs/briefs/fp-view.md`) hands the gun to the left hand
  (`left_hand`, holding the grip and frame: `L_CRADLE`, its thumb turned to `L_THUMB_TIP`/`L_THUMB_TURN_TIP` by
  `HeldHand.reach_thumb`, its fingers closed onto the steel by `HeldHand.close_until` then `wrap_tip` against
  `ContactGrid`, the gun's mesh as 2 mm cubes baked to `assets/weapons/colt_saa_contact.bin` by
  `tools/bake_contact.gd`; solved once a session, `_solved`) while the right
  (`HandModel.set_loading`) works the gate: to the ejector rod's head (`ROD_HEAD`) for each empty, each
  round carried in by its pinch (`colt.r_load*`, `_pinch`; the index closed to a case's width from the
  thumb, the other three round spare rounds in the palm, `R_SPARE`; the index's pad on the rod,
  `ROD_PAD`) over `insert_time` (`PUSH_FROM`, `PUSH_HOME`), the hand drawn back between touches
  (`PARK_BACK`, `PARK_SIDE`); `tests/test_gun_reload_hands.gd`. Two paces
  (`RevolverState.pace`): hurried (someone after you, `PlayerSleep.hostile_near`, or a shot in the last
  `hurry_after_shot` s) the tuned times, else `calm_pace` times them (`hurry_forced`; the lab's `--calm`).
  Cocking, the thumb rides the spur (`colt.thumb_spur`, `HandModel.set_thumb(amount, hammer_deg)`); the
  hands' give is a spring over the pose, shown only (`_nudge`, `GIVE_*`).
  The Colt's hip pose (`colt.hip`, turned to show its side), aimed cant (`colt.aim_cant`) and the
  rifle's (`win73.hip`, `win73.aim_cant`) are holds too.
  `GunKick` is the kick: a damped spring shoved by each shot (it rises over `kick_rise`, comes back,
  dips and settles), one on the gun and one on your view (`WeaponViewmodel._kick_shot`), its dials
  in each gun's tuning; what's left of it when you fire again turns the shot. `tests/test_gun_feel.gd`
  measures it (and the rhythm, reload, sway) frame by frame against the feel ranges.
  `Winchester73Viewmodel` (6; #734 step 2) + `Winchester73State`/`Winchester73Model`
  (`config/winchester73.tres`, proposed): the gun lab's `win73` model promoted (`assets/weapons/
  winchester73.glb`, `winchester73_rig.json`: every moving part a node on its pivot, driven by the rig);
  Q the lever (tap: a stroke; held: stays open), the hammer key (middle mouse, Alt) half cock / full,
  R one round through the gate, H slings it; the Colt's belt is its ammunition (`state.shares`); poses
  from the model's markers (the eye 38 cm behind the notch), the right HeldHand on a pivot at the
  lever's pin riding the loop, to the gate to load; `shoulder` 0..1 blends sway, shake
  (`WeaponViewmodel.shake_factor`) and spread from the hip's to the aimed. The rifle's report is
  `report_rifle`/`rolling_rifle` (SynthSounds, `GameAudio.gunshot`'s ids). The lever on a live round throws it
  out and the screen says so with what's left (#2010, `live_line`, `live_thrown`). `Rope` (src/structures)
  is what the rope shot cuts (`Layers.ROPES`, Ballistics' `rope` meta); the gun lab's rope range
  (`win73/rope_range.gd`, F5's last stop) and `test_gun_feel`'s rope shot use it.
  `Ballistics.fire_charge()` flies a shotgun charge as separate pellets. `DynamiteViewmodel` is the
  stick in hand; held E plants it where you aim on any structure piece or the ground, lit on letting go
  (#506: `plant_spot`, `claims_use`, which PlayerShove asks; `DynamiteStick.stick_to` holds it until
  its piece breaks; `BlastTuning` plant_*; a planted stick's hiss is `Events.noise` `fuse`, which
  OutlawBrain hears; `experiments/plant_dynamite/`). Bundles (#647, brief `docs/briefs/dynamite-bundles.md`):
  R held `make_time` ties `bundle_sticks` loose sticks into one (`making` kept; `bundles`,
  `hold_bundle`, a tap switches: `_read_r`); a bundle is a `DynamiteStick` of `sticks` (their kg,
  `layout`/`radius_of`), thrown shorter; planted it's wired (`DynamiteStick.wire`) and waits unlit,
  `max_bundles` at once (`at_cap`, `bundles_set`); Q aimed lights its fuse (`aimed_charge`).
  `PlungerViewmodel` (5): fire held pushes the handle home, `DynamiteStick.fire_wired` sets every
  wired bundle off a tick apart (`fire_spread_ticks`); `save_all`/`restore_all` keep them;
  `BlastTuning` bundle_sticks/make_time/max_bundles/push_time; bridge `weapon plunger`, `bundle X Y Z
  [STICKS]`, `plunge [SPREAD]`, `dynamite X Y Z [FUSE] [STICKS]`. `BucketViewmodel` (4) is a water bucket: R fills it at a `water_source` (troughs),
  LMB throws it as drops on their own arcs, each handed to `FireSystem.douse()`; `armed` false (a
  held thing people don't take for a weapon: PlayerDeeds, the shout, OutlawBrain).
  **Carrying it on the move** (#1885): `GunCarry` (one a gun, `WeaponViewmodel.carry`; dials `config/gun_carry.json`,
  a block a gun, the shotgun `as` the rifle): an amount 0 (the ready: each gun's hip pose) .. 1 (carried) at
  `raise_time`/`lower_time`, eased; the walk's carry and the run's blended by gait (`walk_pos/rot`, `run_pos/rot`,
  offsets on the pose), a swing with the stride (`swing`, `swing_walk`; the pistol's pitch one wave a stride, #1911:
  `LocomotionTuning.pistol_wave/accent`), a jolt on landing (`PlayerMotion.landed`);
  a kick (`PlayerShove.move`) pulls it in as at a run; aimed, loading (`_working`) or within `ready_hold` of a
  shot at a walk it stays up. A squeeze with the gun down is kept (`_waits_to_raise`, `hold_shot`) and pulled once
  it's up (`_raised_shot`); what's left of its turn goes on the shot's line (`aim_off`). `bob`/`lag` scale the
  body's push on each gun. Posing: `game_views.gd --guns=revolver,winchester,shotgun --only=walk,run,run_swing`.
  Empty hands running: `PlayerArmSwing` (src/player). Tests `test_gun_carry.gd`.
