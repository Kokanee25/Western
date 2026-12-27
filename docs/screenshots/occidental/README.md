# Salt Creek · The New Occidental

[Cottonwoods and wind](#round-4--cottonwoods-and-wind) · [Saloon daylight](#round-3--saloon-daylight) · [Ground](#round-1--ground) · [Wood](#round-2--wood) · [Run the lab](../../../tools/occidental/README.md)

Godot 4.7.2 captured these views under fixed sunlight with software Vulkan. Each pair uses the same camera. Select a picture to see it at full size. This small scene leaves out the surrounding town.

## Round 4 · Cottonwoods and wind

Two cottonwoods frame the saloon. Look for the shade on the side walk, bunchgrass around the posts and dust blowing across the road. The red siding has a little chalking and grime.

![Cottonwoods framing the New Occidental, with a clear approach to the stairs](grove-corner.jpg)

### Four seconds on the corner

The camera and sun stay fixed. Watch the leaves and the moving patches of light on the wall to the left of the door.

![A breeze moving the cottonwoods and their shadows on the saloon](grove-wind.gif)

### At walking height

**Before** · Round 3 daylight

![The original approach to the saloon under Round 3 daylight](light-entry-trial.jpg)

**After** · Round 4 under the same sun

![Bunchgrass and shade beside the stairs, leaving the walkway clear](grove-entry.jpg)

### Across the street

**Before** · Round 3 daylight

![The street before planting](light-corner-trial.jpg)

**After** · Round 4

![Matching camera with the new cottonwoods and roadside details](grove-corner.jpg)

Both new control captures matched the Round 3 frames exactly. The smaller exterior scene omits the street props, people, furnishings and interior lighting. Some preview textures were limited to 512 pixels. The loop uses 40 frames from Godot and plays at 10 fps.

Run `python3 tools/occidental/lab.py play grove` to see the corner in the valley, or `python3 tools/occidental/lab.py play light` to compare. The live scene checks both tree sites against the town's paths and props.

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
