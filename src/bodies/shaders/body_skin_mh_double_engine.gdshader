shader_type spatial;
// body_skin_mh_engine seen from both sides (as body_skin_mh_double): the judge's before (#2127).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, sss_mode_skin;
#define REAL_LOOK
#define MH_SKIN

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
