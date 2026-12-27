shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Full resolution reflected view, sampled through slightly uneven glass.
// Subtle scatter keeps fine mullions and distant highlights from sparkling.
uniform sampler2D reflected : source_color, filter_linear, repeat_disable;
uniform sampler2D scuff : filter_linear_mipmap, repeat_enable;
varying vec2 plane;

void vertex() {
	plane = (MODEL_MATRIX * vec4(VERTEX,1.0)).zy;
}

void fragment() {
	float grain = texture(scuff,plane*vec2(0.61,0.41)).r-0.5;
	float wipe = texture(scuff,plane*vec2(1.8,0.24)+vec2(0.17,0.82)).r-0.5;
	float rim = min(min(UV.x, 1.0-UV.x),min(UV.y,1.0-UV.y));
	float clarity = smoothstep(0.0,0.073,rim+grain*0.044+wipe*0.019);
	vec2 p = vec2(1.0-SCREEN_UV.x,SCREEN_UV.y) + vec2(grain,wipe)*0.0014;
	vec2 span = vec2(1.56+0.34*grain+0.80*(1.0-clarity))/vec2(textureSize(reflected,0));
	vec3 reflection = vec3(0.0);
	for(int x=-1; x<=1; x++) {
		for(int y=-1; y<=1; y++) {
			float weight = (x==0 ? 0.5 : 0.25)*(y==0 ? 0.5 : 0.25);
			reflection += texture(reflected,p+span*vec2(float(x),float(y))).rgb*weight;
		}
	}
	float peak = max(reflection.r,max(reflection.g,reflection.b));
	vec3 silver = vec3(0.42,0.49,0.46)*(0.94+grain*0.13+wipe*0.09);
	vec3 oxide = mix(vec3(0.005,0.003,0.002),vec3(0.009,0.010,0.009),clarity);
	ALBEDO = oxide + reflection*silver*(0.22+0.78*clarity)/(1.0+peak*1.26);
}
