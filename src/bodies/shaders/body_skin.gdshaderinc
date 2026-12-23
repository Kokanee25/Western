// A person's skin and clothes: the pixel texture laid on in the mesh's own space (like the rest of
// the body parts) or by its UVs (the generated body: BodyMesh), opened where wounds have torn it
// (see wounds.gdshaderinc). Included by body_skin.gdshader (one-sided) and
// body_skin_double.gdshader (open garments seen from inside: vests, brims, bandanas).
// Lit tile by tile like every surface (src/render/tiles.gdshaderinc; P switches it).

#include "res://src/bodies/shaders/wounds.gdshaderinc"
#include "res://src/render/tiles.gdshaderinc"
#include "res://src/render/real_look.gdshaderinc"

// A MetaHuman's pieces (#2108): the Character Studio's materials (its studio/godot/metahuman
// mh_skin, mh_eye and the grooms', docs/METAHUMAN.md) brought into this one skin path, so his
// wounds and gore are this file's as every man's. body_skin_mh(_double).gdshader (MH_SKIN: SRMF as
// Unreal uses it, a tiled pore normal over his own, Godot's skin subsurface scattering with
// transmission), body_eye_mh.gdshader (MH_EYE: the iris seen through the cornea, the lids' shadow
// and the tear line's wet rim from his eyes' vertex colour) and body_groom_mh.gdshader (MH_GROOM:
// the cards' coverage blended, not cut, and the strands' anisotropic sheen along his flow maps).
// Each defines REAL_LOOK itself: a MetaHuman is never drawn with the painted men's settings (no
// light steps, squares or painted light). Set by HumanBody._mh_material.
// His eyes' two wet overlays (#2127), Unreal's own meshes: body_eyeshade_mh.gdshader (MH_EYESHADE: the
// occlusion shell over the lid opening) and body_tearline_mh.gdshader (MH_TEARLINE: the tear line).
#if defined(MH_SKIN) || defined(MH_EYE) || defined(MH_GROOM)
#define MH
#endif
#if defined(MH_EYESHADE) || defined(MH_TEARLINE)
#define MH_EYE_WET
#endif
#ifdef MH
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
#endif
#ifdef MH_SKIN
uniform sampler2D srmf_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool has_srmf = false;
uniform sampler2D pore_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_pores = false;
uniform float pore_tile = 24.0;
uniform float pore_strength = 0.35;
uniform float spec_scale = 1.0;
uniform float sss = 0.55;
uniform vec4 trans_colour : source_color = vec4(0.85, 0.25, 0.15, 1.0);
uniform float trans_depth = 0.35;
uniform float trans_boost = 0.25;
// Specular occlusion where the skin holds no light (a pore, a crease): the map's red, 1 open; none
// in this export (Unreal's specular in SRMF already darkens them), the hook for #2109's.
uniform sampler2D cavity_tex : hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool has_cavity = false;
uniform float cavity_strength = 1.0;
// Wrinkles (#2127, for #2109's expressions): two of Unreal's wrinkle normal maps, each with an RGBA
// mask of four regions; a region's weight (wrinkle_a/b, set from his face's shapes by
// HumanBody.set_wrinkles) blends its wrinkles in over his own normal map.
uniform sampler2D wrinkle_tex_a : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wrinkle_mask_a : hint_default_black, filter_linear_mipmap;
uniform sampler2D wrinkle_tex_b : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D wrinkle_mask_b : hint_default_black, filter_linear_mipmap;
uniform bool has_wrinkles = false;
uniform vec4 wrinkle_a = vec4(0.0);
uniform vec4 wrinkle_b = vec4(0.0);
#ifdef MH_SKIN_LIGHT
// The skin's own light (#2127; light() below): a pre-integrated diffuse and two specular lobes.
uniform sampler2D skin_lut : filter_linear, repeat_disable;
uniform bool has_lut = false;
uniform float curve_scale = 4.0;
uniform float blur_r = 0.8;
uniform float blur_g = 0.45;
uniform float lobe_sharp = 0.65;
uniform float lobe_broad = 1.3;
uniform float lobe_mix = 0.25;
uniform float toksvig = 1.0;
varying vec3 mh_geo_n;
varying float mh_curve;
varying float mh_spec;
#endif
#endif
#ifdef MH_EYE
uniform vec2 iris_centre = vec2(0.5, 0.5);
uniform float iris_radius = 0.155;
uniform float iris_depth = 0.035;
uniform float lid_shadow = 0.75;
uniform float rim_gloss = 1.0;
uniform float eye_normal = 0.4;
// (#2126) the cornea's tear film (the clearcoat) and the sclera's sheen under it.
uniform float cornea_coat = 0.4;
uniform float cornea_roughness = 0.08;
uniform float sclera_roughness = 0.1;
#ifdef MH_EYE_LIGHT
// (#2127) The cornea refracts (his own eyes' measures: 35 mm a UV unit, the iris 5.4 mm across its
// half, the cornea's top 2.1 mm over it) and the limbal ring; dials in HumanBody.mh_eye.
uniform float cornea_ior = 1.336;
uniform float chamber_depth = 0.06;
uniform float cornea_slope = 4.7;
uniform float limbal = 0.55;
uniform float limbal_width = 0.22;
uniform float iris_concave = 0.45;
// Unreal's map of the iris is dark, brightened by its eye shader; so here (the pupil stays black).
uniform float iris_gain = 1.5;
uniform float sclera_wrap = 0.2;
varying vec3 mh_iris_n;
varying float mh_iris;
varying float mh_film;
#endif
#endif
#ifdef MH_EYESHADE
// How dark the shell gets at the upper lid, the lower and the corners, and how far in each reaches
// (of the opening: 1 lid to lid, or corner to corner); shade_tint the colour of its full dark.
uniform float shade_upper = 0.8;
uniform float shade_upper_reach = 0.55;
uniform float shade_lower = 0.35;
uniform float shade_lower_reach = 0.3;
uniform float shade_corner = 0.6;
uniform float shade_corner_reach = 0.2;
uniform vec3 shade_dark = vec3(0.1, 0.05, 0.035);
#endif
#ifdef MH_TEARLINE
uniform float tear_gloss = 0.24;
uniform float tear_roughness = 0.32;
// What's left of it in the pocket by the nose, where it can't know the lids shade it, and glared.
uniform float tear_corner = 0.12;
// How far it breaks into glints along the lid (0: one even line, which reads painted).
uniform float tear_broken = 0.75;
#endif
#ifdef MH_EYE_WET
// Nearer the camera than it lies (m), so the eyeball's cornea doesn't come through it.
uniform float wet_lift = 0.0005;
#endif
#ifdef MH_GROOM
uniform sampler2D flow_tex : hint_default_white, filter_linear_mipmap;
uniform bool has_flow = false;
uniform float groom_anisotropy = 0.6;
uniform float groom_specular = 0.25;
uniform float groom_roughness = 0.55;
// Coverage × this, so a card's strands thinned by the mipmaps still read at their density.
uniform float groom_density = 1.0;
// (#2126) The strands' coverage read this many mip levels softer (+) or sharper (-) than the
// screen asks: his cards' strands are solid, even-width texels (the beard's: 87% clear, 11% solid),
// which drawn as they are cut a hard edge; softer, each strand and the outline fall off over a pixel
// or two. 0 (none) by default: HumanBody.mh_groom_soften says what was tried.
uniform float groom_soften = 0.0;
// Cards seen edge-on fade out below this |N·V| (a card's strands seen along their plane drew as
// one solid line: the beard's outline at his jaw and cheek); 0 = none.
uniform float groom_edge = 0.0;
#ifdef MH_GROOM_LIGHT
// (#2127 step 5) The strands' own two highlights, light(): the cuticle's tilt (radians) that parts them,
// how rough each is along the strand, and how strong.
uniform float hair_tilt = 0.035;
uniform float hair_rough = 0.5;
uniform float hair_rough_second = 0.6;
uniform float hair_sheen = 1.0;
uniform float hair_second = 1.6;
varying vec3 mh_strand;  // root to tip, view space
#endif
#endif

uniform sampler2D albedo_tex : source_color, GRID_FILTER, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 5.0;
uniform float roughness_value = 0.8;
// A groom's cards (a MetaHuman's hair, #889): the texture's alpha is the strands' coverage, cut here.
uniform float alpha_cut = 0.0;
// The generated body: texture by UV (uv_scale per UV unit), and wounds placed by the rest-pose
// position in the segment's own space, carried in CUSTOM0 (the mesh itself is skinned).
uniform bool use_uv = false;
uniform bool use_custom_pos = false;
// The eyes are wet: within eye_radius of either eyeball's centre (same space as local_pos) the
// surface is glossy, so a lamp puts a glint in them. The head's pieces only; radius 0 = none.
uniform vec3 eye_r_pos = vec3(0.0);
uniform vec3 eye_l_pos = vec3(0.0);
uniform float eye_radius = 0.0;
// How much brighter the whites and glint drawn in a painted eye are (the pale texels inside the
// wet-eye sphere: light, with little colour; the lids and iris round them don't count), so a man's
// eyes read clear and bright under a brim as the painting's do. 1 = as painted; set per man from
// his model's report ("eye_gain", PeopleBodies.report()).
uniform float eye_gain = 1.0;
// A weathered, stern face drawn over his painted one, placed from the eyes (eye_r_pos, eye_l_pos:
// head-centred, y up; the head's pieces only), so it stays on him as he turns and moves (Sean,
// 2026-10-12: the saloon painting's man is weathered and frowning, eyes in shadow under heavy
// brows, where ours was a pale mask with big white eyes). Each 0 = off; set per man from his
// model's report ("weathered", PeopleBodies.report()). face_skin: his skin's colour times this where
// the texture is skin (warm, mid, not the hair or the whites); face_brows: heavy dark brows over
// each eye, their inner ends pulled down (face_frown also draws the two creases between them);
// face_sockets: the lids and sockets round each eye shaded, so the eyes sit back in shadow;
// face_whites: the painted whites dimmed and narrowed to the eye's middle (1 = to the iris's
// colour at the corners).
uniform vec3 face_skin = vec3(1.0);
// The gore lab (gameplay, at Sean's word): his face going grey and waxy in shock and in death
// (HumanBody._after_step; ATLS: pale, cool, clammy). 0 = his own colour.
uniform float pallor = 0.0;
uniform float face_brows = 0.0;
uniform float face_frown = 0.0;
uniform float face_sockets = 0.0;
uniform float face_whites = 0.0;
// Light in flat steps, not a smooth ramp: the painting's faces and cloth are blocks of colour with
// hard edges between light and shade. Steps per unit of (gamma-space) light; 0 = smooth.
uniform float light_steps = 4.0;
// A painted texture (tools/paint_bake.gd): it covers this rect of the piece's UVs (x, y, w, h;
// w 0 = not painted, UV × uv_scale as before). Its colours are the painting's as seen on screen,
// light, shade and the lamps' warmth painted in, so they're turned back into what the game's grade
// (ACES, then paint_contrast) shows as those colours. self_lit of that glows as painted; the rest
// is lit by the scene's lights × paint_gain, by their brightness only (their colour is painted in
// already), each light easing off towards paint_limit × painted, wrapped round him (paint_wrap: light reaches that far past side-on, as the shading is
// painted in too; a lamp behind him still only lights his back), and not by the sky or ambient
// (self_lit stands in for it).
uniform vec4 uv_rect = vec4(0.0);
uniform float self_lit = 0.0;
uniform float paint_gain = 1.0;
uniform float paint_wrap = 0.6;
uniform float paint_limit = 1.3;
// How much of each light's own colour reaches a painted part (0: its brightness only, as the
// painted colours already hold the lamps' warmth; 1: its full colour, as an unpainted part).
// The painted-light brief (the characters session, 2026-10-15): a painterly man's painting stays
// how he looks and each light only changes his colour and amount, so the campfire warms the side
// facing it and the night round him darkens and cools him. Eased channel by channel towards
// paint_limit, so a hot orange lamp warms him without driving his face to flat orange.
uniform float paint_tint = 0.0;
// The sun's own ceiling for a painted part, as a share of paint_limit (roadmap 1.2, 2026-10-16):
// in the saloon several lamps each stay under the limit, but in the street one strong sun is
// nearly all the light, and capped at the limit it left the painted cowboy at 0.61 of his paint at
// golden hour (tools/face_light.py). At 3.5 he's 0.91 there and the saloon's 1.03 as before (its
// lamps aren't directional). 1 = as before.
uniform float paint_sun_limit = 3.5;
// The most all the lights together make a person, × his own colour (painted or not; its top
// channel). paint_limit
// holds each light alone on a painted part, and nothing held an unpainted one: 2026-10-14, the
// characters session's portrait men (unpainted, their Rodin skins) in the saloon's lamps lit
// their faces to 2.4-2.7x at the 90th percentile and clipped a quarter to two fifths of them.
// Up to light_knee of it the lights add as they come; past that they ease off towards light_cap.
// 0 = no cap.
uniform float light_cap = 1.35;
uniform float light_knee = 0.6;
uniform float paint_contrast = 1.08;
// How much of the scene's ambient light a painted part takes (0: none, self_lit stands in for
// it; 1: lit like everything else, the hybrid finish's way).
uniform float paint_ambient = 0.0;
// For tools/face_light.py only (screenshots.gd --face-probe; 0 in the game): > 0 shows the piece
// as painted, unlit (its colour ÷ this exposure, so the grade gives back the paint); < 0 black.
uniform float paint_probe = 0.0;
// Texels a side in one of the painted texture's squares (lit as one): 1, or 3 on the face, whose
// eyes are drawn finer than its squares.
uniform float square_texels = 1.0;
// The surface-blocks look: what the lower bands of light lean toward (skin's half-light warm).
uniform vec3 shade_tint : source_color = vec3(1.0);

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = use_custom_pos ? CUSTOM0.xyz : VERTEX;
	local_normal = NORMAL;
#ifdef MH_EYE_WET
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.xyz *= 1.0 - wet_lift / max(length(seen.xyz), 0.05);
	POSITION = PROJECTION_MATRIX * seen;
#endif
}

vec3 plane_sample(vec2 uv) {
	if (block_soft > 0.0) {
		vec2 size = vec2(textureSize(albedo_tex, 0));
		return tile_sample_soft(albedo_tex, tile_soft_point(uv * size), size, dFdx(uv), dFdy(uv)).rgb;
	}
	return texture(albedo_tex, uv).rgb;
}

vec3 triplanar(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return plane_sample(p.zy * uv_scale) * w.x + plane_sample(p.xz * uv_scale) * w.y + plane_sample(p.xy * uv_scale) * w.z;
}

#include "res://src/render/aces.gdshaderinc"

// A painted colour (linear, as sampled) → the scene colour the grade shows as that colour.
vec3 painted_to_scene(vec3 c) {
	vec3 s = clamp(0.5 + (to_srgb(c) - 0.5) / paint_contrast, 0.0, 1.0);
	return aces_inverse(from_srgb(s));
}

// How much of a box (half sizes) the point is inside, 1 inside, 0 out, hard edged (the painting
// draws a brow as a block of dark, not a soft smudge).
float face_box(vec2 p, vec2 half_size) {
	return step(abs(p.x), half_size.x) * step(abs(p.y), half_size.y);
}

// face_skin, face_brows, face_frown, face_sockets and face_whites on the head's texture colour.
vec3 weathered_face(vec3 base, vec3 p) {
	// Nothing asked for (every man without a "weathered" report): his face as painted.
	if (face_brows + face_frown + face_sockets + face_whites == 0.0 && face_skin == vec3(1.0)) {
		return base;
	}
	vec3 mid = 0.5 * (eye_r_pos + eye_l_pos);
	vec3 across = normalize(eye_r_pos - eye_l_pos);
	float s = 0.5 * distance(eye_r_pos, eye_l_pos);  // half the eyes' spacing: the face's unit
	// Forward: from the head's centre (this space's origin) out through the eyes.
	vec3 fwd = normalize(vec3(mid.x, 0.0, mid.z));
	vec3 d = p - mid;
	// Only the front of the face, near the eyes.
	if (dot(d, fwd) < -0.9 * s || length(d) > 3.2 * s) {
		return base;
	}
	float top = max(max(base.r, base.g), base.b);
	float low = min(min(base.r, base.g), base.b);
	// Skin: warm (red over blue), mid bright, not pale (the whites) or dark (hair, brows).
	float skin = step(0.12, top) * step(top, 0.95) * smoothstep(0.08, 0.2, (base.r - base.b) / max(top, 1e-3))
			* step(low / max(top, 1e-3), 0.82);
	// The texture's own baked highlights (a hot forehead and nose) pressed toward the skin's mid
	// tone, then his colour: the light on him is the scene's, not the photo's.
	float lum = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 flat_skin = base * clamp(mix(1.0, 0.11 / max(lum, 1e-3), 0.6), 0.5, 1.6);
	base = mix(base, flat_skin * face_skin, skin);
	float grey = dot(base, vec3(0.3, 0.55, 0.15));
	base = mix(base, vec3(grey) * vec3(0.95, 0.97, 1.02) * 1.08, pallor * skin * 0.85);
	float x = dot(d, across) / s;  // + toward his right eye
	float y = d.y / s;
	float shade = 1.0;
	for (int k = 0; k < 2; k++) {
		float side = k == 0 ? 1.0 : -1.0;
		// In the eye's own frame: u out from the nose, v up.
		vec2 e = vec2(x * side - 1.0, y);
		float inner = clamp(-e.x, 0.0, 1.0);  // 1 at the eye's inner end
		// The brow: a band above the eye, its inner end lower (the frown) and thicker.
		float b0 = 0.62 - 0.22 * face_frown * (e.x < 0.0 ? inner * 1.6 : -0.1 * e.x);
		float brow = face_box(vec2(e.x + 0.05, e.y - b0), vec2(0.85, 0.15 + 0.06 * inner)) * face_brows;
		shade = min(shade, mix(1.0, 0.22, brow));
		// The socket and lids: the eye's ellipse and a band above it, the outside of the eyeball.
		float sock = step(length(vec2(e.x / 0.78, (e.y - 0.08) / 0.5)), 1.0);
		float in_eye = step(length(vec2(e.x / 0.5, e.y / 0.24)), 1.0);
		shade = min(shade, mix(1.0, 0.55, sock * (1.0 - in_eye) * face_sockets));
		// The whites: dimmed, and toward the corners turned to the lids' colour.
		float pale = smoothstep(0.55, 0.8, low / max(top, 1e-4)) * step(0.2, top) * in_eye;
		float corner = smoothstep(0.18, 0.42, abs(e.x));
		base = mix(base, base * mix(0.45, 0.25, corner), pale * face_whites);
	}
	// The frown's two creases between the brows.
	float crease = (face_box(vec2(x - 0.16, y - 0.42), vec2(0.045, 0.22)) + face_box(vec2(x + 0.16, y - 0.42), vec2(0.045, 0.22)));
	shade = min(shade, mix(1.0, 0.6, min(crease, 1.0) * face_frown));
	return base * shade;
}

#ifdef MH
// A tangent frame from the screen derivatives of position and UV (Schüler, "Normal Mapping Without
// Precomputed Tangents", ShaderX5 2006 / thetenthplanet.de 2013): the pieces carry no tangents.
// Columns: tangent (+u), binormal (up the texture, -v: the maps are OpenGL's, as Godot's), normal.
mat3 mh_frame(vec3 n, vec3 p, vec2 uv) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, n);
	vec3 dp1perp = cross(n, dp1);
	vec3 t = dp2perp * duv1.x + dp1perp * duv2.x;
	vec3 b = dp2perp * duv1.y + dp1perp * duv2.y;
	float m = max(dot(t, t), dot(b, b));
	if (m < 1e-20) {
		return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0), n);
	}
	float inv = inversesqrt(m);
	return mat3(t * inv, -b * inv, n);
}
#endif

#ifdef MH_EYE_WET
void fragment() {
	// Torn open here, the lids are gone and their shadow and tears with them.
	if (wound_reach(local_pos) < 2.2) {
		discard;
	}
#ifdef MH_EYESHADE
	// Its UVs: u corner to corner, v from the upper lid (0) to the lower (1). Multiplied over the eye
	// (blend_mul), so it's a shadow in any light, never a colour of its own.
	float upper = shade_upper * (1.0 - smoothstep(0.0, shade_upper_reach, UV.y));
	float lower = shade_lower * (1.0 - smoothstep(0.0, shade_lower_reach, 1.0 - UV.y));
	float corner = shade_corner * (1.0 - smoothstep(0.0, shade_corner_reach, min(UV.x, 1.0 - UV.x)));
	float k = 1.0 - (1.0 - upper) * (1.0 - lower) * (1.0 - corner);
	ALBEDO = mix(vec3(1.0), shade_dark, k);
#else
	// Only its shine, added over the lid's edge (blend_add, no colour of its own).
	ALBEDO = vec3(0.0);
	SPECULAR = 0.5;
	ROUGHNESS = tear_roughness;
	// Each eye's ribbon runs corner to corner along v, the two opposite ways (his left's in the low u).
	float inner = UV.x < 0.32 ? 1.0 - UV.y : UV.y;
	float along = UV.y * 46.0;
	float cell = floor(along);
	vec2 bead = fract(sin(vec2(cell, cell + 1.0) * 12.9898 + step(UV.x, 0.32) * 4.1) * 43758.5453);
	float beads = smoothstep(0.35, 0.9, mix(bead.x, bead.y, smoothstep(0.0, 1.0, fract(along))));
	ALPHA = tear_gloss * mix(tear_corner, 1.0, smoothstep(0.12, 0.32, inner)) * mix(1.0, beads, tear_broken);
#endif
}
#else
void fragment() {
	bool painted = uv_rect.z > 0.0;
	vec2 tuv = painted ? (UV - uv_rect.xy) / uv_rect.zw : UV * uv_scale;
	// The tile this fragment is in (tiles.gdshaderinc), counted in tiles: by UV (a painted
	// texture's squares are square_texels a side: the face's eyes are drawn finer than its
	// squares), or by the plane the triplanar texture mostly comes from. Light is worked out once,
	// at the tile's centre. All before any discard, since it takes screen derivatives.
	vec2 tsize = vec2(textureSize(albedo_tex, 0));
	float per_tile = painted ? max(square_texels, 1.0) : 1.0;
	vec2 t;
	if (use_uv) {
		t = tuv * tsize / per_tile;
	} else {
		vec3 an = abs(local_normal);
		vec3 p = local_pos * uv_scale;
		t = (an.x > an.y && an.x > an.z ? p.zy : (an.y > an.z ? p.xz : p.xy)) * tsize;
	}
	bool soft = block_soft > 0.0;
	vec2 centre = soft ? tile_soft_point(t) : tile_centre(t);
	vec2 tuv_dx = dFdx(tuv);
	vec2 tuv_dy = dFdy(tuv);
#ifndef REAL_LOOK
	tile_light_at(t, centre, VERTEX, NORMAL, LIGHT_VERTEX, NORMAL, 0.05);
#endif
	vec3 base;
#ifdef REAL_LOOK
	// The real look: the texture as it is, filtered (no tile a colour), lit by the scene's
	// lights as any surface is (the engine's own light: no painted light, no glow, no steps).
	bool real = true;
#else
	bool real = false;
#endif
	if (!use_uv) {
		base = triplanar(local_pos, local_normal);
	} else if (soft) {
		// Soft block edges: the texture's own texels (the face's finer eyes included) blended
		// only across their edges.
		base = tile_sample_soft(albedo_tex, tile_soft_point(tuv * tsize), tsize, tuv_dx, tuv_dy).rgb;
	} else if (per_tile > 1.0 || real) {
		base = texture(albedo_tex, tuv).rgb;
	} else {
		// One colour a tile: its own texel's (ragged tiles move only the edges between them).
		base = textureGrad(albedo_tex, centre / tsize, tuv_dx, tuv_dy).rgb;
	}
#ifdef MH
	mat3 frame = mh_frame(normalize(NORMAL), VERTEX, tuv);
#endif
#ifdef MH_EYE
	// The iris seen through the cornea: sampled offset along the view (refraction as parallax).
	float iris = 1.0 - smoothstep(iris_radius * 0.92, iris_radius * 1.04, length(tuv - iris_centre));
#ifdef MH_EYE_LIGHT
	// The iris through the cornea: the ray to the camera bent at the wet surface (Snell; the aqueous
	// humour's 1.336) and followed down to the iris's flat plane, as deep under the cornea as the
	// chamber is there. The eye's own axis from the surface normal: a cornea leans away from it by
	// cornea_slope a UV unit from the pupil (measured on his eyeball). (The idea: Jimenez, "Next
	// Generation Character Rendering", GDC 2013; the code is this file's own.)
	vec2 from_pupil = tuv - iris_centre;
	float out_uv = length(from_pupil);
	vec3 en = normalize(NORMAL);
	vec3 eu = frame[0];
	vec3 ev = -frame[1];
	vec3 radial = out_uv > 1e-4 ? normalize(eu * from_pupil.x + ev * from_pupil.y) : vec3(0.0);
	float lean = min(out_uv, iris_radius * 1.1) * cornea_slope;
	vec3 axis = normalize(en * cos(lean) - radial * sin(lean));
	eu = normalize(eu - axis * dot(eu, axis));
	ev = normalize(ev - axis * dot(ev, axis));
	vec3 bent = refract(-VIEW, en, 1.0 / cornea_ior);
	float across = out_uv / iris_radius;
	float down = chamber_depth * max(1.0 - across * across, 0.0);
	vec3 walk = bent * (down / max(-dot(bent, axis), 0.35));
	vec2 seen_at = from_pupil + vec2(dot(walk, eu), dot(walk, ev));
	if (across < 1.0) {
		// A ray that would pass the iris's root meets the limbus there.
		seen_at *= min(1.0, iris_radius * 0.99 / max(length(seen_at), 1e-5));
	}
	base = texture(albedo_tex, iris_centre + seen_at).rgb * mix(1.0, iris_gain, iris);
	// The limbal ring: the dark soft edge where the cornea meets the white.
	float ring = length(seen_at) / iris_radius;
	base *= 1.0 - limbal * smoothstep(1.0 - limbal_width, 1.0, ring) * (1.0 - smoothstep(1.0, 1.0 + limbal_width * 0.6, ring));
	mh_iris = iris;
	// The iris is a shallow dish: lit from one side, its far side glows (light()).
	mh_iris_n = normalize(axis - iris_concave * (eu * seen_at.x + ev * seen_at.y) / iris_radius);
#else
	vec3 tv = vec3(dot(VIEW, frame[0]), -dot(VIEW, frame[1]), dot(VIEW, frame[2]));
	base = texture(albedo_tex, tuv - tv.xy / max(tv.z, 0.35) * iris_depth * iris).rgb;
#endif
	// The lids' shadow (R: the light they leave) and the tear line's wet rim (G), per vertex.
	base *= mix(1.0 - lid_shadow, 1.0, COLOR.r);
#endif
	base *= tint.rgb;
	float glow = 0.0;
	if (painted && !real) {
		base = painted_to_scene(base);
		glow = self_lit;
	}
#ifdef MH_GROOM
	// The strands' coverage blended (soft, no speckle), its dense core in the depth prepass.
	ALPHA = clamp(texture(albedo_tex, tuv, groom_soften).a * groom_density, 0.0, 1.0);
	if (groom_edge > 0.0) {
		ALPHA *= smoothstep(0.0, groom_edge, abs(dot(normalize(NORMAL), VIEW)));
	}
#else
	if (alpha_cut > 0.0 && texture(albedo_tex, tuv).a < alpha_cut) {
		discard;
	}
#endif
	float reach = wound_reach(local_pos);
	ROUGHNESS = roughness_value;
	float eye_boost = 1.0;
#ifdef MH
	// His eyes are their own meshes (MH_EYE): no wet sphere on his skin, no painted face over it;
	// only the gore lab's pallor.
	if (eye_radius > 0.0 && pallor > 0.0) {
		base = mix(base, vec3(dot(base, vec3(0.3, 0.55, 0.15))) * vec3(0.95, 0.97, 1.02) * 1.08, pallor * 0.85);
	}
#ifdef MH_SKIN
	vec4 s = has_srmf ? texture(srmf_tex, tuv) : vec4(0.5, roughness_value, 0.0, 1.0);
	ROUGHNESS = clamp(s.g, 0.2, 1.0);
	SPECULAR = clamp(s.r * spec_scale, 0.0, 1.0);
	vec3 n1 = has_normal ? texture(normal_tex, tuv).xyz * 2.0 - 1.0 : vec3(0.0, 0.0, 1.0);
	if (has_wrinkles) {
		float wa = clamp(dot(texture(wrinkle_mask_a, tuv), wrinkle_a), 0.0, 1.0);
		float wb = clamp(dot(texture(wrinkle_mask_b, tuv), wrinkle_b), 0.0, 1.0);
		if (wa > 0.0) {
			n1 = mix(n1, texture(wrinkle_tex_a, tuv).xyz * 2.0 - 1.0, wa);
		}
		if (wb > 0.0) {
			n1 = mix(n1, texture(wrinkle_tex_b, tuv).xyz * 2.0 - 1.0, wb);
		}
	}
	vec3 n2 = has_pores ? texture(pore_tex, tuv * pore_tile).xyz * 2.0 - 1.0 : vec3(0.0, 0.0, 1.0);
	vec3 nt = vec3(n1.xy + n2.xy * pore_strength, n1.z);
#ifdef MH_SKIN_LIGHT
	// Where the pores and creases are finer than a pixel their filtered normals come out short: the
	// spread of the normals under it, which widens the highlight instead of letting it sparkle
	// (Toksvig, "Mipmapping Normal Maps", 2005). Then the skin's own light's inputs (light()).
	float nlen = clamp(length(n1) * mix(1.0, length(n2), pore_strength), 0.05, 1.0);
	float a0 = ROUGHNESS * ROUGHNESS;
	ROUGHNESS = sqrt(sqrt(a0 * a0 + toksvig * (1.0 - nlen) / nlen));
	vec3 ng = normalize(NORMAL);
	mh_geo_n = ng;
	// His curvature (1/mm) from how fast the unbumped surface turns across the pixel.
	mh_curve = length(fwidth(ng)) / max(length(fwidth(VERTEX)), 1e-6) * 0.001 * curve_scale * smoothstep(1.4, 2.2, reach);
#endif
	NORMAL = normalize(frame * normalize(nt));
	if (has_cavity) {
		SPECULAR *= mix(1.0, texture(cavity_tex, tuv).r, cavity_strength);
	}
#ifdef MH_SKIN_LIGHT
	mh_spec = SPECULAR;
#endif
	// Light through his ears, nose and lids; none through a wound's raw edge.
	float sss_here = sss * smoothstep(1.4, 2.2, reach);
	SSS_STRENGTH = sss_here;
	SSS_TRANSMITTANCE_COLOR = trans_colour;
	SSS_TRANSMITTANCE_DEPTH = trans_depth;
	SSS_TRANSMITTANCE_BOOST = trans_boost * smoothstep(1.4, 2.2, reach);
#endif
#ifdef MH_EYE
	// Wet, not a mirror (a mirror-smooth cornea's highlight blew white under a near lamp: the Studio).
	// The sclera under the tear film and the cornea's clearcoat are dials (#2126, HumanBody.mh_eye).
	ROUGHNESS = mix(sclera_roughness, sclera_roughness * 0.8, COLOR.g);
	SPECULAR = mix(0.4, 0.6, COLOR.g * rim_gloss);
#ifdef MH_EYE_LIGHT
	mh_film = SPECULAR;
#endif
	CLEARCOAT = cornea_coat;
	CLEARCOAT_ROUGHNESS = cornea_roughness;
	if (has_normal) {
		vec3 ne = texture(normal_tex, tuv).xyz * 2.0 - 1.0;
		ne.xy *= eye_normal * (1.0 - iris);
		NORMAL = normalize(frame * normalize(ne));
	}
#endif
#ifdef MH_GROOM
	SPECULAR = groom_specular;
	ROUGHNESS = groom_roughness;
	if (has_flow) {
		// The strand's direction in the card (RG, 0.5 neutral; A its strength), as Godot's
		// StandardMaterial3D reads an anisotropy flow map (and the Studio's mh_paint writes it).
		vec3 f = texture(flow_tex, tuv).rga;
		TANGENT = frame[0];
		BINORMAL = frame[1];
		ANISOTROPY = groom_anisotropy * f.b;
		ANISOTROPY_FLOW = f.rg * 2.0 - 1.0;
	}
#ifdef MH_GROOM_LIGHT
	// Along the strand from its root to its tip: his cards' roots are at the top of their texture, where the
	// frame's second axis points; the flow map leans it within the card.
	vec2 lie = has_flow ? texture(flow_tex, tuv).rg * 2.0 - 1.0 : vec2(0.0, 1.0);
	mh_strand = -normalize(frame[0] * lie.x + frame[1] * lie.y + vec3(1e-6));
#endif
#endif
#else
	if (eye_radius > 0.0 && min(distance(local_pos, eye_r_pos), distance(local_pos, eye_l_pos)) < eye_radius) {
		float top = max(max(base.r, base.g), base.b);
		float pale = smoothstep(0.55, 0.8, min(min(base.r, base.g), base.b) / max(top, 1e-4)) * step(0.2, top);
		// Only the painted eye is wet, not the skin round it: the sphere is the anatomy's eye and
		// a hair of lid, wider than a Studio man's painted eye, and glossy skin there caught the
		// day sky as a pale oval round each eye (Sean, 2026-10-25).
		ROUGHNESS = mix(roughness_value, 0.12, pale);
		SPECULAR = mix(0.5, 0.9, pale);
		eye_boost = mix(1.0, eye_gain, pale);
	}
	if (eye_radius > 0.0) {
		base = weathered_face(base, local_pos);
	}
#endif
	if (reach < 1.0) {
		if (!reduced_gore) {
			discard;
		}
		base = vec3(0.16, 0.02, 0.02);
		ROUGHNESS = 0.35;
	} else if (reach < 1.4) {
		// Torn edge: raw flesh at the lip, then soaked cloth or skin.
		float lip = step(reach, 1.15);
		base = mix(vec3(0.3, 0.03, 0.03), vec3(0.55, 0.12, 0.1), lip * (reduced_gore ? 0.0 : 1.0));
		ROUGHNESS = 0.4;
	} else if (reach < 2.2) {
		base = mix(base * vec3(0.45, 0.12, 0.1), base, (reach - 1.4) / 0.8);
	}
	ALBEDO = base * (1.0 - glow) * (painted && !real ? paint_gain : 1.0) * eye_boost;
	EMISSION = base * glow;
	if (paint_probe != 0.0) {
		ALBEDO = vec3(0.0);
		EMISSION = paint_probe > 0.0 ? base / paint_probe : vec3(0.0);
	}
	if (painted && real) {
		// Skin and cloth: a soft sheen, no painted ambient (the wet eyes keep theirs).
		if (ROUGHNESS > 0.3) {
			SPECULAR = 0.3;
			ROUGHNESS = max(ROUGHNESS, 0.55);
		}
	} else if (painted) {
		AO = paint_ambient;
		// Painted matt: no sheen of the sky or the room on him (a night sky turned his shirt blue).
		SPECULAR = 0.0;
	}
}
#endif

#if defined(MH_SKIN_LIGHT) || defined(MH_EYE_LIGHT)
float mh_ggx(float ndh, float a) {
	float a2 = a * a;
	float d = ndh * ndh * (a2 - 1.0) + 1.0;
	return a2 / (PI * d * d);
}
#endif

#ifdef MH_EYE_LIGHT
// A MetaHuman's eyes' own light (#2127; the shaders are art's). Godot's single normal lights the iris as
// if it were painted on the cornea; here each light is bent through the cornea onto the iris's dish, so
// the side away from the lamp glows (what makes an eye read as deep), the white is wrapped a little (it
// scatters) and the wet surface keeps the two sheens it had: the film over the white (ROUGHNESS,
// SPECULAR) and the cornea's coat (cornea_coat, cornea_roughness). The ambient stays the engine's.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float white = max((ndl + sclera_wrap) / (1.0 + sclera_wrap), 0.0) / (1.0 + sclera_wrap);
	vec3 into = refract(-LIGHT, NORMAL, 1.0 / cornea_ior);
	float dish = max(dot(-into, mh_iris_n), 0.0) * smoothstep(-0.05, 0.15, ndl);
	DIFFUSE_LIGHT += mix(white, dish, mh_iris) * LIGHT_COLOR * ATTENUATION / PI;
	if (ndl > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float ndv = max(dot(NORMAL, VIEW), 1e-4);
		float grazing = pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
		float film = max(ROUGHNESS, 0.05);
		film *= film;
		float coat = max(cornea_roughness, 0.05);
		coat *= coat;
		float f0 = 0.16 * mh_film * mh_film;
		float shine = mh_ggx(ndh, film) * (f0 + (1.0 - f0) * grazing) * 0.5 / mix(2.0 * ndl * ndv, ndl + ndv, film)
				+ cornea_coat * mh_ggx(ndh, coat) * (0.04 + 0.96 * grazing) * 0.5 / mix(2.0 * ndl * ndv, ndl + ndv, coat);
		SPECULAR_LIGHT += ndl * shine * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
	}
}
#endif

#ifdef MH_GROOM_LIGHT
// A MetaHuman's hair's own light (#2127; the shaders are art's). A strand is a fibre, not a surface: it
// throws light back in cones round itself, twice (Marschner et al., "Light Scattering from Human Hair
// Fibers", SIGGRAPH 2003). First off its scales, the lamp's own colour; then, through the strand, off its
// far side and out again, the hair's colour, wider and softer. The scales tilt towards the tip, so the
// first lands nearer the root and the second nearer the tip: two bands, not Godot's one stretched
// highlight. The lobes' cheap fits: Karis, "Physically Based Hair Shading in Unreal", SIGGRAPH 2016. The
// diffuse is a plain cosine; the ambient and reflections stay the engine's.
float mh_cone(float at, float wide) {
	return exp(-0.5 * at * at / (wide * wide)) / (wide * 2.5066);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += max(ndl, 0.0) * LIGHT_COLOR * ATTENUATION / PI;
	// The strands on the side of him away from the lamp are in the others' shade.
	float faces = smoothstep(-0.2, 0.4, ndl);
	if (faces > 0.0) {
		float sl = clamp(dot(mh_strand, LIGHT), -1.0, 1.0);
		float sv = clamp(dot(mh_strand, VIEW), -1.0, 1.0);
		// Half the angle between the two along the strand, and the angle between them round it.
		float cos_d = sqrt(max(0.5 + 0.5 * (sqrt((1.0 - sl * sl) * (1.0 - sv * sv)) + sl * sv), 1e-4));
		vec3 l = LIGHT - mh_strand * sl;
		vec3 v = VIEW - mh_strand * sv;
		float cos_p = clamp(dot(l, v) / sqrt(max(dot(l, l) * dot(v, v), 1e-6)), -1.0, 1.0);
		float f0 = 0.0465;  // (hair's index of refraction, 1.55)
		float f = f0 + (1.0 - f0) * pow(1.0 - sqrt(clamp(0.5 + 0.5 * dot(LIGHT, VIEW), 0.0, 1.0)), 5.0);
		float a = hair_rough * hair_rough;
		float b = hair_rough_second * hair_rough_second;
		float first = mh_cone(sl + sv + 2.0 * hair_tilt, a) * 0.25 * sqrt(0.5 + 0.5 * cos_p) * f;
		float g = f0 + (1.0 - f0) * pow(1.0 - 0.5 * cos_d, 5.0);
		float second = mh_cone(sl + sv - 4.0 * hair_tilt, b) * exp(17.0 * cos_p - 16.78) * (1.0 - g) * (1.0 - g) * g;
		vec3 through = pow(max(ALBEDO, vec3(1e-4)), vec3(0.8 / cos_d));
		SPECULAR_LIGHT += (hair_sheen * first + hair_second * second * through) * faces * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
	}
}
#endif

#ifdef MH_SKIN_LIGHT
// A MetaHuman's skin's own light (#2127; the shaders are art's). Replaces Godot's Burley diffuse
// and single Schlick-GGX lobe for each light; the ambient, reflections and the screen-space
// scattering (SSS_STRENGTH) stay the engine's. Godot's shadow-map transmittance is lost with a
// custom light() (its own light_compute adds it only without one): with trans_boost 0 it lit only
// a back-lit ear's far side.
// - Diffuse: pre-integrated over the skin's curvature (Penner and Borshukov, "Pre-Integrated Skin
//   Shading", GPU Pro 2, 2011; the table tools/characters/skin_lut.py): light carried round the
//   curve under the surface, so the terminator runs red, not grey. Red scatters furthest, so its
//   normal leans furthest to the unbumped surface (blur_r, blur_g; blue keeps every pore): the
//   paper's blurred-normal trick.
// - Specular: two GGX lobes, a sharp oily one (roughness x lobe_sharp) over a broad sheen
//   (x lobe_broad), lobe_mix the sharp one's share: Unreal's skin's dual specular as its
//   documentation describes it (Subsurface Profile: Roughness 0, Roughness 1, Lobe Mix); Fresnel
//   and visibility as Godot's own (Schlick, Smith-GGX), f0 0.16 SPECULAR² as Godot's.

float mh_lut(float ndl, float v, int c) {
	vec2 at = vec2(clamp(ndl * 0.5 + 0.5, 0.0, 1.0) * (127.0 / 128.0) + 0.5 / 128.0, v);
	float x = texture(skin_lut, at)[c];
	return x * x;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 d;
	if (has_lut) {
		float v = sqrt(clamp(mh_curve, 0.0, 1.0)) * (63.0 / 64.0) + 0.5 / 64.0;
		d = vec3(mh_lut(dot(normalize(mix(NORMAL, mh_geo_n, blur_r)), LIGHT), v, 0),
				mh_lut(dot(normalize(mix(NORMAL, mh_geo_n, blur_g)), LIGHT), v, 1),
				mh_lut(ndl, v, 2));
	} else {
		d = vec3(max(ndl, 0.0));
	}
	DIFFUSE_LIGHT += d * LIGHT_COLOR * ATTENUATION / PI;
	if (ndl > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
		float ndv = max(dot(NORMAL, VIEW), 1e-4);
		float ldh = clamp(dot(LIGHT, h), 0.0, 1.0);
		float as = max(ROUGHNESS * lobe_sharp, 0.08);
		float ab = min(ROUGHNESS * lobe_broad, 1.0);
		as *= as;
		ab *= ab;
		float dd = mix(mh_ggx(ndh, ab), mh_ggx(ndh, as), lobe_mix);
		float am = mix(ab, as, lobe_mix);
		float vis = clamp(0.5 / mix(2.0 * ndl * ndv, ndl + ndv, am), 0.0, 1.0);
		float f0 = 0.16 * mh_spec * mh_spec;
		float f = f0 + (clamp(50.0 * f0, 0.0, 1.0) - f0) * pow(1.0 - ldh, 5.0);
		SPECULAR_LIGHT += ndl * dd * vis * f * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
	}
}
#endif

#ifndef REAL_LOOK
void light() {
	// Lambert, stepped in gamma space so the steps look even; shadows are in ATTENUATION.
	float w = uv_rect.z > 0.0 ? paint_wrap : 0.0;
	float k = clamp((dot(NORMAL, LIGHT) + w) / (1.0 + w), 0.0, 1.0);
	k *= ATTENUATION;
	// The surface-blocks look's bands win over the material's own steps.
	float steps = light_bands > 0.0 ? light_bands : light_steps;
	if (steps > 0.0) {
		float g = pow(k, 1.0 / 2.2);
		k = pow(floor(g * steps + 0.5) / steps, 2.2);
	}
	vec3 add;
	if (uv_rect.z > 0.0) {
		// How much brighter than painted this light makes him (ALBEDO carries paint_gain), eased
		// off towards paint_limit so a lamp at his elbow doesn't burn the painted colours out.
		vec3 col = mix(vec3(dot(LIGHT_COLOR, vec3(0.2126, 0.7152, 0.0722))), LIGHT_COLOR, paint_tint);
		vec3 m = k * col / PI * paint_gain;
		float lim = paint_limit * (LIGHT_IS_DIRECTIONAL ? paint_sun_limit : 1.0);
		add = m / (1.0 + m / lim) / paint_gain;
	} else {
		add = k * LIGHT_COLOR * (light_bands > 0.0 ? mix(shade_tint, vec3(1.0), k) : vec3(1.0)) / PI;
	}
	if (light_cap > 0.0) {
		// The lights so far (DIFFUSE_LIGHT, already eased) un-eased, this one added, the whole
		// eased again: held under light_cap whatever order the lights come in. Measured on his
		// colour's top channel (a warm lamp on warm skin lifts the red far more than the whole:
		// the clipping was the red), so no channel passes light_cap × his own.
		float top = max(max(ALBEDO.r, ALBEDO.g), max(ALBEDO.b, 1e-4));
		vec3 sum = DIFFUSE_LIGHT + add;
		float so_far = max(max(DIFFUSE_LIGHT.r * ALBEDO.r, DIFFUSE_LIGHT.g * ALBEDO.g), DIFFUSE_LIGHT.b * ALBEDO.b) / top;
		float a = max(max(add.r * ALBEDO.r, add.g * ALBEDO.g), add.b * ALBEDO.b) / top;
		float whole = max(max(sum.r * ALBEDO.r, sum.g * ALBEDO.g), sum.b * ALBEDO.b) / top;
		float c = light_cap;
		float kn = c * light_knee;
		float s0 = min(so_far, c * 0.9999);
		float raw = s0 <= kn ? s0 : kn - (c - kn) * log(1.0 - (s0 - kn) / (c - kn));
		float t = raw + a;
		float held = t <= kn ? t : kn + (c - kn) * (1.0 - exp(-(t - kn) / (c - kn)));
		DIFFUSE_LIGHT = sum * (held / max(whole, 1e-5));
	} else {
		DIFFUSE_LIGHT += add;
	}
	// Only wet things shine (the eyes): a small hard glint. Not on a painted head (the
	// characters session, 2026-10-15): its eyes' glints are painted in, and the eyeball's radius
	// reaches its lower lids, which glinted white.
	if (ROUGHNESS < 0.3 && uv_rect.z <= 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 120.0) * ATTENUATION;
		SPECULAR_LIGHT += step(0.5, s) * LIGHT_COLOR * 0.35;
	}
}
#endif
