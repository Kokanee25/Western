# Western · Costume and bedside animation studies

Open a stage as a standalone Godot 4.8 project. The parent folder's `.gdignore` keeps the projects out of the Western game import.

| Start here | Performance |
| --- | --- |
| [Stage 15](Stage15/README.md) | Doctor at the side of the iron cot. The sheriff's wool blanket settles and the simulation stops. |
| [Stage 14](Stage14/README.md) | Original drape test at the head of the examination table. |
| [Stage 13](Stage13/README.md) · [12](Stage12/README.md) · [11](Stage11/README.md) | Walnut jacket removal, elbow clearance and shoulder roll. Stages 12 and 13 include their baked motion. |
| [Stage 10](Stage10/README.md) · [09](Stage09/README.md) | Pearl buttons, finger contact and fabric clearance. |
| [Stage 08](Stage08/README.md) | Standing shirt study. Press **1** for the pearl-button blouse or **2** for the overhead pullover. Both leave the existing corset in place. |
| [Stage 07](Stage07/README.md) | Seated glove and stocking routine. Press **1** for the glove or **2** for the stocking. |
| [Stage 06](Stage06/README.md) | Glove performance and earlier stocking motion. |
| [01](Stage01/README.md) · [02](Stage02/README.md) · [03](Stage03/README.md) · [04](Stage04/README.md) · [05](Stage05/README.md) | Earlier fit and removal studies. |

## Run from a Western checkout

Use a checkout with the Git LFS model and textures downloaded. From the repository root in PowerShell, copy the actor into the selected stage projects and start the shirt study.

```powershell
$base = 'experiments/occidental_stage'
foreach ($stage in 'Stage07','Stage08','Stage09','Stage10') {
    $people = New-Item -ItemType Directory -Force -Path "$base/$stage/assets/people"
    foreach ($suffix in '.glb','_head.png','_skin.png') {
        Copy-Item -LiteralPath "assets/people/working_girl_s3_talking$suffix" -Destination $people
    }
}
godot --path "$base/Stage08" --audio-driver Dummy
```

Use `Stage07` in the last command for the seated routine. The stage folders also support a sibling `Kett04Game` checkout containing the actor. The Windows launchers look for the sibling Gore01 installation or Godot on PATH.

## Jacket and bedside projects

For the jacket studies, place the two original GLBs in the assets folder of each stage as described in the Stage 13 notes. Keep Stage 12 alongside Stage 13 for the comparison and rebake. Each take is stored in seven binary parts. The Windows play launchers restore their own wool.bin on first use. Before opening these projects directly in Godot or running the Python tools, run the following from the repository root in PowerShell. It checks each restored file against its original SHA-256 and leaves any existing bake alone.

~~~powershell
./experiments/occidental_stage/Restore-Motion.ps1
~~~

For the two bedside projects, make the game's assets folder available under each project. From the root of a local Windows checkout with the game assets present, run the following once.

~~~powershell
$base = 'experiments/occidental_stage'
foreach ($stage in 'Stage14','Stage15') {
    $target = "$base/$stage/assets"
    if (!(Test-Path -LiteralPath $target)) {
        New-Item -ItemType Junction -Path $target -Target (Resolve-Path 'assets').Path
    }
}
godot --path "$base/Stage15" --audio-driver Dummy
~~~

Review videos, rendered frames, engine builds and private character models stay local. Each stage has its own instructions. These standalone experiments leave the live game and its missions unchanged.
