shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
uniform float seconds = 0.0;
varying float visibility;

void vertex() {
	float seed = float(INSTANCE_ID);
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 drift = vec3(sin(0.53*seconds+seed), sin(0.89*seconds+seed*7.92),
			cos(0.42*seconds+seed*0.32));
	p += drift * vec3(0.13,0.052,0.12);
	float d = distance(p,CAMERA_POSITION_WORLD);
	vec3 top = INV_VIEW_MATRIX[1].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	float scale = 0.65 + 0.9*fract(seed*0.791);
	vec3 pos = p + scale * (right*VERTEX.x + top*VERTEX.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos,1.0);
	visibility = smoothstep(0.48,1.42,d)*(1.0-smoothstep(3.2,7.0,d));
}

void fragment() {
	float f = smoothstep(0.0,1.0,1.0-2.0*length(UV-0.5));
	ALBEDO = vec3(0.84,0.76,0.62);
	BACKLIGHT = vec3(0.75,0.74,0.72);
	NORMAL = VIEW;
	ALPHA = 0.36*f*visibility;
}
