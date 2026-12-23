shader_type spatial;
// The judge's before (#2127 step 5): body_groom_mh.gdshader with Godot's one stretched highlight in place
// of the strands' own two. HumanBody.mh_hair "light" 0, or `--mh-hair-light=off`.
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
#define REAL_LOOK
#define MH_GROOM

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
