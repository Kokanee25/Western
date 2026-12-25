shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;
uniform float glow = 1.0;
uniform float burner = 0.18;
varying vec3 local;
varying vec3 eye;
void vertex() {
	local = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
}

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 V = normalize(VIEW);
	float facing = abs(dot(N,V));
	float f = pow(1.0-facing,4.2);
	vec3 ray = normalize(local-eye);
	vec3 wick = vec3(0.0,burner+0.022,0.0);
	vec3 along = eye + ray * dot(wick-eye,ray) - wick;
	float d = length(along*vec3(1.0,0.67,1.0));
	float halo = exp(-d*56.0)*glow;
	float heat = exp(-abs(local.y-burner-0.017)*23.0)*glow;
	float smoke = smoothstep(burner+0.093,burner+0.195,local.y);
	// The visible flame lives inside the chimney. Only a weak veil and the
	// highlights at glancing angles belong to the glass.
	ALBEDO = mix(vec3(0.24,0.29,0.26),vec3(0.16,0.12,0.084),smoke);
	ROUGHNESS = 0.088 + 0.052*smoke;
	SPECULAR = 0.43;
	METALLIC = 0.0;
	EMISSION = vec3(1.0,0.51,0.16)*(0.56*heat*f+0.86*halo) + vec3(0.12,0.13,0.12)*f;
	ALPHA = clamp(0.025 + 0.028*smoke + 0.39*f + 0.17*halo,0.0,0.55);
}
