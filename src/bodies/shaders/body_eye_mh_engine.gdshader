shader_type spatial;
// The judge's before (#2127 step 2): body_eye_mh.gdshader without its own light, refraction or limbal
// ring (the iris by parallax, Godot's light). HumanBody.mh_eye "wet" 0, or `--mh-eye-wet=off`.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define REAL_LOOK
#define MH_EYE

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
