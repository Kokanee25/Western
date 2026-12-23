shader_type spatial;
// A MetaHuman's grooms (#2108: hair, beard, mustache, brows, lashes): body_skin.gdshaderinc's
// MetaHuman path (MH_GROOM). The cards' coverage blended, not cut (the cut speckled his beard and
// brows); the dense core of the strands drawn in the depth prepass, so it sorts against his face,
// casts its shadow and is in the depth the anti-aliasing reads. Seen from both sides.
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
#define REAL_LOOK
#define MH_GROOM
#define MH_GROOM_LIGHT

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
