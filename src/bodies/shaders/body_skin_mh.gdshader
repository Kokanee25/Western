shader_type spatial;
// A MetaHuman's skin (#2108): body_skin.gdshaderinc's MetaHuman path (MH_SKIN), wounds and all.
render_mode cull_back, diffuse_burley, specular_schlick_ggx, sss_mode_skin;
#define REAL_LOOK
#define MH_SKIN
#define MH_SKIN_LIGHT

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
