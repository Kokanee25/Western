shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;
uniform sampler2D background : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 beer_glass : source_color;
uniform float dark = 0.44;
uniform float seed = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float mu = clamp(abs(dot(n,v)),0.0,1.0);
	float f = pow(1.0-mu,3.7);
	float foot = (1.0-smoothstep(0.03,0.087,UV.y));
	float lip = smoothstep(0.845,0.91,UV.y);
	float edge = max(foot,lip);
	float thickness = 0.67 + 0.22/(mu+0.11) + edge*0.6;
	float ripple = sin(local.y*174.0 + 0.5*sin(43.0*local.z)+seed)
			* sin(45.0*local.x + local.y*31.0);
	vec3 tint = pow(max(beer_glass,vec3(0.012)), vec3(thickness*0.82));
	vec2 bend = n.xy * vec2(0.008,0.003) * (1.0-0.5*mu) * (1.0+0.14*ripple);
	vec3 through = textureLod(background, SCREEN_UV - bend, 0.23).rgb;
	// Grazing light down the sides of the bottle, broken by mould ripples.
	float sx = n.x + 0.018*ripple;
	float streak = exp(-pow(abs(sx+0.795)*14.0,2.0))*0.43;
	streak += exp(-pow(abs(sx-0.88)*19.0,2.0))*0.55;
	streak += exp(-pow(abs(sx+0.66)*40.0,2.0))*0.15;
	streak *= 1.0-smoothstep(0.14,0.71,abs(n.y));
	float divide = abs(fract(UV.x*2.0)-0.5);
	float seam = 1.0-smoothstep(0.003,0.008+fwidth(divide),divide);
	// The thick heel and the rim return more light. Give clear bottles
	// a sharper highlight so their profiles survive against the mirror.
	float clear = 1.0-smoothstep(0.22,0.66,dark);
	float stripe = (0.16+0.105*edge)*streak + seam*0.009 + f*0.087;
	stripe *= 1.0+clear*0.74;
	ALBEDO = tint * (0.069 + 0.042*edge);
	ROUGHNESS = 0.136 + 0.031*ripple + 0.05*edge;
	SPECULAR = 0.49;
	METALLIC = 0.0;
	EMISSION = through*tint*(1.0-0.72*f) + mix(vec3(1.0),tint,0.23)*stripe
			+ tint*0.028*(f+0.48*edge);
	ALPHA = clamp(dark + f*0.32 + edge*0.22 + 0.25*streak,0.14,0.965);
}
