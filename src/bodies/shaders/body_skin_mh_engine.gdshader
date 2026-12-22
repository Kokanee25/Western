shader_type spatial;
// A MetaHuman's skin lit by Godot's own light (Burley, one GGX lobe, its transmittance): body_skin_mh
// without its own light() (#2127), for the judge's before (HumanBody.mh_skin "light" 0).
render_mode cull_back, diffuse_burley, specular_schlick_ggx, sss_mode_skin;
#define REAL_LOOK
#define MH_SKIN

#include "res://src/bodies/shaders/body_skin.gdshaderinc"
