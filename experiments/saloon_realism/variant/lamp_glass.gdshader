shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;
uniform float glow = 1.0;
uniform float burner = 0.18;
uniform float lip = 0.38;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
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
	float f = pow(1.0-facing,2.5);
	vec3 ray = normalize(local-eye);
	vec3 wick = vec3(0.0,burner+0.022,0.0);
	vec3 along = eye + ray * dot(wick-eye,ray) - wick;
	float d = length(along*vec3(1.0,0.67,1.0));
	float halo = exp(-d*56.0)*glow;
	float heat = exp(-abs(local.y-burner-0.017)*23.0)*glow;
	float smoke = smoothstep(burner+0.093,burner+0.195,local.y);
	// The visible flame lives inside the chimney. Only a weak veil and the
	// highlights at glancing angles belong to the glass.
	float height=local.y-burner;
	float rim=smoothstep(lip-0.003,lip,local.y);
	float bulb=1.0-smoothstep(0.02,0.082,abs(height-0.04));
	// A thin curved wall shifts the timber seen through the lamp. Limit the
	// offset at the silhouette and attenuate the background when the wick is near.
	vec2 bend=vec2(N.x,N.y*0.62)*vec2(0.013,0.019)*(0.32+0.68*bulb);
	vec3 transmitted=textureLod(scene,clamp(SCREEN_UV-bend,vec2(0.001),vec2(0.999)),0.0).rgb;
	float cover=0.38*(1.0-smoothstep(0.06,0.48,halo));
	float line=exp(-pow(abs(N.x-0.78)/0.046,2.0))*(0.87-0.55*bulb)
			+exp(-pow(abs(N.x+0.89)/0.036,2.0))*(0.4+0.33*bulb);
	float streak=line*(0.14+0.77*heat)*(0.65+0.35*cos(29.0*height));
	ALBEDO = vec3(0.007,0.008,0.007);
	ROUGHNESS = 0.088 + 0.052*smoke;
	SPECULAR = 0.43;
	METALLIC = 0.0;
	EMISSION = transmitted*(1.0-0.52*f-0.14*smoke)*(1.0-0.93*halo)
			+vec3(1.0,0.40,0.073)*(0.39*heat*f+1.78*halo)
			+vec3(0.55,0.41,0.23)*(streak+0.27*rim)+vec3(0.094,0.1,0.095)*f;
	ALPHA = clamp(cover+0.27*f+0.23*rim+0.15*halo,0.0,0.75);
}
