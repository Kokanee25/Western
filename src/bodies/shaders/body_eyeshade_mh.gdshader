shader_type spatial;
// A MetaHuman's eye occlusion shell (#2127): the lids' soft shadow, over the lid opening and moved by the
// lids (body_skin.gdshaderinc's MH_EYESHADE). Multiplied over the eye; no light, fog or shadow of its own.
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#define REAL_LOOK
#define MH_EYESHADE

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
