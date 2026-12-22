shader_type spatial;
// A MetaHuman's tear line (#2127): the wet edge along both lids, its shine alone added over the eye
// (body_skin.gdshaderinc's MH_TEARLINE).
render_mode blend_add, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx, fog_disabled;
#define REAL_LOOK
#define MH_TEARLINE

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
