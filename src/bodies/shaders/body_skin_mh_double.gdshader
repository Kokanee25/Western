shader_type spatial;
// A MetaHuman's skin seen from both sides (his talking head, as body_skin_double): see body_skin_mh.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, sss_mode_skin;
#define REAL_LOOK
#define MH_SKIN
#define MH_SKIN_LIGHT

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
