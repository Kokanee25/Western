# Occidental lab

[View both rounds of Godot screenshots](../../docs/screenshots/occidental/README.md)

This branch starts from Western main at `18877bb`. It uses the game's valley, player, saloon, day cycle, terrain and scanned materials. The default launch stays on the existing look. The trial is confined to the north boardwalk between the crossroads and saloon yard.

[Backyard](https://github.com/RezAIT00/backyard) is a reference for how daylight, shade and fine detail read at walking distance. Salt Creek stays in 1882. Check the ground at the foot of the steps, the transition onto the boards and the view through the doorway. The target is a street that looks used, with a clear path to the door.

## Play

Use the normal Godot 4.7.2 project setup, including the native library. On Linux, `bash tools/setup.sh` builds and imports the project with Rust installed. From the repository root, run one of the following.

```sh
python3 tools/occidental/lab.py play control
python3 tools/occidental/lab.py play verge
python3 tools/occidental/lab.py play porch
python3 tools/occidental/lab.py play daylight
python3 tools/occidental/lab.py play both
```

The player starts at the crossroads. Walk east with the saloon on the left. Follow the boardwalk to the steps, go into the bar, then look back out. The control uses Remington Soft. The verge trial adds patches of coarser, less orange dirt, small stones and dry grass beside the walk. It uses the valley’s terrain heights and scanned meshes. The new stones and grass have their own tints and shadow-casting batches. They add no collision bodies. The porch trial adds the saloon wood pass to the verge. The daylight trial changes the grade alone. The `both` mode keeps its original meaning of daylight plus verge. Use `--godot PATH` if the executable isn't on PATH.

## Inspect the ground

```sh
python3 tools/occidental/lab.py ground
```

Open the printed `index.html` in a browser. The file includes all four frames and works offline. Choose **Road edge** or **Stairs** and drag across the image. The left side shows the original ground and the right shows the trial.

This small scene builds one terrain block, the boardwalk and steps, and nearby pebbles, clods and grass. It uses fixed sunlight and the same two cameras for both versions. Use it to check the spacing of grass, shadows under stones and the worn path to the stairs. It leaves out the surrounding buildings, day cycle and period grade. Use the valley comparison below for those.

## Inspect the wood

```sh
python3 tools/occidental/lab.py ground porch
```

This pair holds the improved ground fixed and swaps only the saloon walk. Compare the edge of the steps, the planks and the posts where they meet the dirt. The trial uses the game’s scanned pine, nail heads, age, grain normals and wear. On the steps, the tread projects 23 mm past the riser. Both pieces share the same damageable member and stay inside the original box. The shader rounds edges through lighting. The deck boards can twist slightly.

To try just the wood in the valley, launch Godot with `-- --real --world=valley --occidental-wood`. The flag is off by default. Try walking up the steps and shooting a plank, and check the shadows at low sun.

## Compare in the valley

```sh
python3 tools/occidental/lab.py compare verge --quick
python3 tools/occidental/lab.py compare verge
python3 tools/occidental/lab.py compare porch
python3 tools/occidental/lab.py compare daylight
python3 tools/occidental/lab.py compare both
```

Each run makes a fresh control and trial under `build/occidental/`. Open the printed index.html to slide between matched views. Quick captures one low-resolution view at noon. The valley porch comparison shows both ground and wood against the original game. The full run covers eight views across noon, low sun and night in the game's existing lighting rig. Its saloon region limits distant buildings. The views freeze people for photography. Check motion in play.

Use the same GPU and resolution for both runs. The reports include clipped and dark pixel fractions, render CPU time and draw calls. Only a real playthrough on the target PC can confirm 60 fps, GPU cost, shadow stability, collision and destruction. A software render can check position and framing but may misrepresent the sky or lighting.

## Decide what graduates

1. Compare the verge alone. Reject floating stones, evenly spaced grass, visible popping or any obstruction at the stairs. Keep the wagon lane bare.
2. Compare daylight alone. Look for grain on the bright trim and detail under the awning. At night the bar and moonlit street should retain their existing colours.
3. Check the combined view in motion, including a shot through the wall and a broken lamp. Record performance against control. Keep changes independently reversible.
4. Check the porch in motion, then window reflections and light through the door. Add a street tree only after finding a watered spot clear of traffic and testing its moving shadows. Move successful changes back separately after review.
