# Salt Creek · The New Occidental

[Saloon daylight](#round-3--saloon-daylight) · [Ground](#round-1--ground) · [Wood](#round-2--wood) · [Run the lab](../../../tools/occidental/README.md)

Godot 4.7.2 captured these views under fixed sunlight with software Vulkan. Each pair uses the same camera. Select a picture to see it at full size. This small scene leaves out the surrounding town.

## Round 3 · Saloon daylight

The valley builder placed the New Occidental on its Salt Creek lot. Both shots keep the ground and wood from the first two rounds. The sun stays in the same position.

### From the street

**Before** · Fixed daylight

![The saloon from the street under the original study light](light-corner-control.jpg)

**After** · Softer sunlight, a warmer haze and a small lift in exposure

![The same view of the saloon with the daylight trial](light-corner-trial.jpg)

### At the steps

**Before**

![Original shade under the balcony and on the entry steps](light-entry-control.jpg)

**After** · Look at the shadow edges on the boards and the shade at the foot of the stairs.

![The same entrance with contact shading and indirect light](light-entry-trial.jpg)

These exterior studies use the game’s sky shader and distant ridges. Furnishings, lamps and reflection probes are off. Some textures were limited to 512 pixels for the preview. Screen-space indirect light uses only what the camera sees.

To compare in the full valley, run `python3 tools/occidental/lab.py play porch` and then `python3 tools/occidental/lab.py play light`. The valley already has a moving sun and indirect light, so the change can look different in play.

## Round 1 · Ground

**Before** · Original dirt beside the boardwalk

![Original dirt alongside the posts](ground-verge-before.jpg)

**After** · Coarser soil, scattered stones and dry grass around the posts

![Ground trial with dry grass and small stones at the edge of the walk](ground-verge-after.jpg)

<details>
<summary>See the stairs before and after the ground pass</summary>

**Before**

![Bare ground at the steps](ground-steps-before.jpg)

**After**

![The approach to the steps stays clear](ground-steps-after.jpg)

</details>

## Round 2 · Wood

Both views keep the improved ground. This round uses higher-resolution wood textures in both captures.

**Before** · Original steps and decking

![Original stairs with the improved ground](wood-steps-before.jpg)

**After** · Scanned pine, worn treads and a shadow under each projecting edge

![Weathered pine steps with recessed risers](wood-steps-after.jpg)

<details>
<summary>See the boardwalk before and after the wood pass</summary>

**Before**

![Original planks and posts](wood-verge-before.jpg)

**After**

![Scanned wood on the planks and posts](wood-verge-after.jpg)

</details>
