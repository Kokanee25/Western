shader_type spatial;
// Thin cloth on the texel grid (#2149: the covered wagon's duck): the shared material's texture and
// look (texel_grid.gdshaderinc), drawn on both faces, with the light that comes through it. Cotton
// duck lets some of the sun through: with the sun behind it the sheet glows warm in the sun's colour
// and its bows stand dark against it from inside. Motivated (#2132): the light is the sun's or a
// lamp's, behind the cloth, nothing added.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://src/render/texel_grid.gdshaderinc"

// The share of the light behind it that comes through one layer (10-12 oz duck, worn: ~0.3-0.4).
uniform float transmit : hint_range(0.0, 1.0) = 0.5;
// Light that reaches a layer through another one (the cover's far side shadows its near side from
// the sun: one layer's worth of it gets through, not the shadow's nothing).
uniform float through_shadow : hint_range(0.0, 1.0) = 0.25;

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Cloth: a rough Lambert in front (no gloss).
	DIFFUSE_LIGHT += max(ndl, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	// Behind it: through the weave, in the cloth's colour (the engine multiplies by the albedo).
	float back = max(-ndl, 0.0);
	float att = LIGHT_IS_DIRECTIONAL ? mix(through_shadow, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += back * att * transmit * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 6.0) * max(ndl, 0.0) * ATTENUATION * 0.02 * LIGHT_COLOR;
}
