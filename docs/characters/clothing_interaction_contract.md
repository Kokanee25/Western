# Salt Creek | Clothing interaction contract 1.0.0

**V31 handoff · 14 December 2026 · candidate for paired testing**  
Owner of exported data is Character Studio. Gameplay owns import, contact, hand motion and release. The first acceptance target is one stationary T1 wearing a wool sack coat. The current Windows build has not been inspected here. Keep existing rig, material boundaries, fit correctives and driver names intact.

## What to deliver first

1. Export one private, full-detail coat with all current materials and fit shapes. Add only **collar_right** first (wearer's right, viewer's left in a frontal view). Choose a pinchable lapel below the collar. Preserve the return edge, underside and lining. Keep nearby shirt geometry wherever a pull can expose it. Avoid a button under the pinch.
2. Author one grip on the visible shell, with enough local loops to form two ridges around a finger pad. Provide one gather corrective and one sparse influence field across every affected primitive, including lining. A half-close and a full-close reference pose help calibrate contact. Additional regions can wait.
3. After final triangulation, UV splitting, material partition and vertex optimization, write the three siblings below. Run the supplied validator on the final bytes. Keep signed-off GLBs immutable. Any re-export needs a new digest and regenerated bindings.
4. Send the private trio, a bind-pose front and profile view, and the current corrective driver to gameplay. Gate further garments on an in-engine close-up. Never put production meshes, samples derived from them or paid textures in the public repo.

## Files and identity

For stem `coat`, ship `coat.glb`, `coat.grip.json` and `coat.grip.bin`. Paths are sibling basenames only. JSON is UTF-8. See [schema](clothing_interaction.schema.json) and the [executable example](../../experiments/clothing_grab/make_fixture.py). Run `python3 validate.py PATH/coat.grip.json` in the experiment directory. The generated example is synthetic and does not describe a real costume.

| Field | Meaning |
|---|---|
| version | Semantic version. Reader 1.0 accepts 1.0.x. Reject unknown majors or newer minors until supported. Patch versions clarify existing behaviour. Optional vendor data lives only under extensions. |
| garment_id, kind, rig_id | Stable lower snake case asset key, category and exact rig profile agreed with Studio. Keep IDs across colour variants. Cache by GLB and mask digests as well. Each worn instance gets its own owner token. |
| glb, masks | Each has file and sha256 of the entire file in lowercase hex. Check before binding. No URLs. |
| layer, covers | Higher integer is farther outside. covers lists underlying kinds, innermost first. Select by actual first visible triangle and reach. Never reach through an obscuring, unsupported layer. Ties on overlapping surfaces require an outfit override. |
| lod, materials | 0 only for interactive assets. Materials map decimal glTF material index strings to responses. Include every affected surface. |
| regions | Unique IDs per garment. Unsupported locations are omitted. Never infer a mirrored anchor. |

Kinds include shirt, waistcoat, sack_coat, duster, dress and jacket. Use a unique garment_id for different cuts. V1 region vocabulary is **collar_left, collar_right, chest_left, chest_right, front_opening, upper_back, sleeve_left, sleeve_right**. Left and right always belong to the wearer. Gameplay chooses hand independently. Add new regions by minor version.

## Surface binding

All indices are zero-based in the **original GLB**. Each region contains an anchor with node (glTF node index), primitive (within that node's mesh), triangle (ordinal in its indexed TRIANGLES stream), corners (three POSITION indices in stream order), bary (three nonnegative weights, sum 1 within 1e-5), normal and tangent (orthogonal unit vectors in the primitive's local bind coordinates). Reject stale corner order, zero area and inward normals. Require an explicit material, finite POSITION, NORMAL and TEXCOORD_0. Production garments use the existing skin with normalized JOINTS_0/WEIGHTS_0 influences, up to four. No extra bones. Bake scale, mirrored transforms and shear before binding. Use a self-contained GLB with ordinary buffer views, no sparse or compressed accessors in this profile.

Distances use metres, time seconds, angles radians unless explicitly converted by a hand API. glTF and Godot are right handed, +Y up. Convert Blender coordinates exactly once on export. Never apply another facing flip. At rest N points out of fabric, T lies along the desired grip across the fold, B = N cross T points toward the collar for a frontal grip. The columns [T,B,N] form the contact basis. Store vectors independently of UV tangents. pad_offset_m is a positive clearance along N to the finger **skin**. reach_m limits hand travel from shoulder. radius_m bounds the authored patch. max_pull_m limits total displacement of its centre from the gathered pose.

At bind, express T in the two triangle edges. Each tick first evaluate body pose and fit correctives, then skin the three points with the same weights and inverse binds as the visible surface. Reconstruct N from posed edge cross product and T from its two stored coefficients, normalize and orthogonalize. Reject degeneracy and impossible orientation flips. Use the barycentric sum for the centre. Apply gather and the bounded pull once and derive the actual pad target from the resulting surface. Never feed the previous tick's displaced position back into the pull request. Do not repick during a hold.

**Remapping is required.** Before Godot import reorders, splits or merges vertices, retain a (node, primitive, source vertex) to runtime copies map, and remap triangles with their winding. Duplicate weights for UV splits. Bind each primitive separately. Using the original indexed arrays directly is valid. A missing map disables interaction for that garment. Never trust Blender vertex numbers, Godot surface order, vertex groups or a nearest-position search across lining and shell.

## Sparse influence stream

For each region, patches identify unique (node, primitive) pairs. byte_offset is from the start of the bin, count is the number of consecutive 12-byte records. Sort slices contiguously by offset, with no padding, aliases or unused trailing data. Within each slice source vertices strictly increase. A record is little endian **u32 POSITION index + eight u8 UNORM channels**, in the order below. Divide by 255. Missing vertices are untouched. Duplicate a record per affected region when patches overlap. Bind only one region per garment in v1. This keeps eight named masks out of the game's occupied vertex channels.

| Byte | Name | Meaning at 1 |
|---|---|---|
| 4 | grip_core | Full motion at the pinch. All three anchor corners use 255. |
| 5 | grip_falloff | Full displacement envelope, at least core. Fade to zero at patch edge. |
| 6 | fabric_compression | Allow maximum gathering near fingers. |
| 7 | fabric_tension | Allow full directional wrinkle detail under pull. |
| 8 | seam_resistance | Suppress free displacement outside the core. |
| 9 | button_constraint | Pin button surroundings. Exclude pinned vertices from core. |
| 10 | lining_follow | Couple an inner surface to the shell. Author corresponding lining patch weights and match seam motion. |
| 11 | fabric_recovery | Full material recovery time. Zero means half that time. |

Outer shell uses lining_follow = 0. For a lining patch mark role lining and multiply free displacement by lining_follow. No layer should be displaced twice. Match duplicate boundary influences and corrective deltas. For buttons that move rigidly attach their transform to the supporting patch in the asset adapter or keep them wholly outside it.

## Shapes and response

Required per region on the anchor mesh is `sc_grip_<region>_gather`, e.g. `sc_grip_collar_right_gather`. Optional suffixes are compress, pull_t_pos, pull_t_neg, pull_b_pos, pull_b_neg and pull_n. Reference them by suffix under shapes. Export glTF mesh.extras.targetNames in target order. Every primitive of each targeted mesh carries matching target slots, with zero deltas on unaffected geometry. Supply POSITION and NORMAL deltas, and matching tangents if the renderer uses them. Preserve the existing fit set by name. Gather includes the sculpted fold and centre lift. Directional shapes add **residual wrinkles only**, never repeat the pull translation. Do not multiply a pre-masked sculpt by the mask again. Check combinations with every fit driver. In a normalized blend pipeline convert deltas correctly or use a separate additive pass.

Each material specifies thickness_m, stiffness (0 soft to 1 firm), damping_ratio (1 critical), recovery_s (time scale), and wrinkle_m (amplitude). These are artist controls. Start a wool test at 0.003, 0.65, 1.0, 0.18 and 0.002 respectively. Calibrate against the real garment. A per-region cap around 0.04 m is a starting point. Transfer excess travel to the actor controller or release. Never stretch to reach a distant hand.

## Runtime handshake

| Direction | Values |
|---|---|
| Request | actor and garment instance token, hand side, world ray, shoulder world transform, requested world pull vector in metres, grip 0–1, dt and release/cancel flags |
| Surface provider | posed undisplaced triangle, morph deltas and active patch in world space, visible layer and validity |
| Solver result | state, selected region and token, world contact frame, pad targets, finger closure, applied displacement, residual vector for actor, normalized tension, release reason |
| Events | contact, held, released and recovered once per transition. Owner loss, invalid LOD, removal, teleport, death and ragdoll cancel ownership immediately. Restore the original rendering and hand owner even on abort. |

Order is select → reach → contact → close → hold/pull → open → recover → idle. The actor owns motion while held. The hand follows the same surface frame as the cloth. Clamp reach and coordinate the free arm, camera and visible sleeve in world space. Snapshot actor velocity before ragdoll handoff. Release before physics takes ownership. Wrinkles can run in a local shader, with collision and grip motion driven by the same underlying displacement. Never allocate full cloth solvers for idle NPCs.

Pin LOD0 before contact and through recovery. If unavailable, decline the grip. Release the pin on cancellation. Keep base meshes immutable. Share read-only data by digest and allocate per-instance state only while interacting.

## Acceptance gates

- Validate schema, hashes, skin profile, primitive IDs, named targets and masks, then verify the same eight channels, material count and posed orientation after actual game import. Reject a corrupt hash, stale corner or swapped layer. Fail closed and leave the ordinary outfit visible.
- Compare rest, half-close, full grip, left/right pull, release and interruption from first-person and profile cameras. Check thumb opposition, pad separation, lining, seams, buttons and exposed skin. Provisional pad gap target ≤ 2 mm while held. Measure surface penetration separately. Check for an unchanged bystander wearing the same resource.
- Profile active minus idle at matched camera, crowd and settings. Report CPU and GPU separately, frame p50/p95/p99, peak incremental memory and first-use stalls. Agree budgets on target hardware before multiplying outfits. A synthetic headless run cannot pass this gate.
