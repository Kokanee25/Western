shader_type spatial;
// A MetaHuman's eyes (#2108): body_skin.gdshaderinc's MetaHuman path (MH_EYE), wounds and all.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define REAL_LOOK
#define MH_EYE
#define MH_EYE_LIGHT

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
