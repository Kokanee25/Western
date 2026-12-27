shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// The observer sees geometry at several depths. Vertex alpha identifies
// sky, street, illuminated glass, pictures or room. These surfaces never light the bar.
uniform float hour = 17.6;
uniform sampler2D oak : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 ray = normalize(p-CAMERA_POSITION_WORLD);
	float height = smoothstep(-0.015,0.19,ray.y);
	bool day = hour < 17.0;
	bool night = hour >= 18.0;
	vec3 sky = mix(vec3(1.15,0.57,0.236),vec3(0.155,0.233,0.39),height);
	if(day) sky = mix(vec3(1.2,1.26,1.31),vec3(0.31,0.67,1.03),height);
	if(night) sky = mix(vec3(0.044,0.061,0.105),vec3(0.009,0.022,0.049),height);
	float grain = texture(oak,p.zy * vec2(1.04,0.38) + p.xx*0.80).r;
	float light = max(0.0,dot(n,normalize(vec3(-0.56,0.83,0.51))));
	vec3 surface = COLOR.rgb * (0.74+0.49*grain)*(0.68+light*0.47);
	if(COLOR.a < 0.12) {
		ALBEDO = sky;
	} else if(COLOR.a < 0.38) {
		float haze = smoothstep(10.0,36.0,p.x);
		vec3 sun = night ? vec3(0.045,0.074,0.17) : (day ? vec3(1.05) : vec3(0.58,0.46,0.45));
		ALBEDO = mix(sun*surface,sky*0.55,0.56*haze);
	} else if(COLOR.a < 0.6) {
		ALBEDO = COLOR.rgb * (night ? 0.88 : (day ? 0.18 : 0.56));
	} else if(COLOR.a < 0.88) {
		// Small oil landscapes, in the shadow of the cornice.
		float h = UV.y;
		vec3 art = mix(vec3(0.32,0.21,0.11),vec3(0.056,0.086,0.11),smoothstep(0.21,0.57,h));
		for(int i=0; i<3; i++){
			float phase = p.z*11.4+float(i)*1.72;
			float ridge = 0.34-0.084*float(i)+0.054*sin(phase)+0.067*sin(phase*0.39)
					+0.016*sin(phase*3.8)+0.1*(grain-0.52);
			vec3 ink = mix(vec3(0.153,0.116,0.093),vec3(0.021,0.034,0.026),float(i)*0.5);
			art = mix(ink,art,smoothstep(ridge-0.006,ridge+0.006,h));
		}
		ALBEDO = art * (0.5+0.6*grain) * (night ? 0.19 : 0.34);
	} else {
		float pools = 0.5+0.5*cos((p.z-8.70)*2.07);
		float glow = 0.19+0.44*pools + 0.31*(1.0-smoothstep(4.0,6.5,p.x));
		float rim = exp(-1.8 * abs(p.z-9.74));
		float floor_fade = smoothstep(0.20,1.55,p.y);
		vec3 tint = day ? vec3(0.45,0.58,0.71) : vec3(0.48,0.40,0.34);
		ALBEDO = surface * (0.27+0.73*floor_fade)
				* (glow*tint + (night ? vec3(0.0) : vec3(0.58,0.4,0.32)*rim));
	}
}
