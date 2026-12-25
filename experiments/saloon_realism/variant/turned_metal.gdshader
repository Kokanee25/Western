shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 alloy : source_color = vec3(0.82, 0.63, 0.34);
uniform float finish = 0.26;
uniform float metal = 0.86;
uniform bool pierced = false;
uniform bool knurl = false;
uniform bool handled = false;
uniform bool font = false;
varying vec3 p;

float hash3(vec3 x) {
	x = fract(x * vec3(0.1031,0.1137,0.1379));
	x += dot(x,x.zyx+19.19);
	return fract((x.x+x.y)*x.z);
}

float stain(vec3 x) {
	vec3 f = fract(x);
	f = f*f*(3.0-2.0*f);
	vec3 i = floor(x);
	vec3 s = vec3(0.0,1.0,0.0);
	return mix(mix(mix(hash3(i),hash3(i+s.yxx),f.x),
	               mix(hash3(i+s.xyx),hash3(i+s.yyx),f.x),f.y),
	           mix(mix(hash3(i+s.xxy),hash3(i+s.yxy),f.x),
	               mix(hash3(i+s.xyy),hash3(i+s.yyy),f.x),f.y),f.z);
}

void vertex() {
	p = VERTEX * 1000.0;
}

void fragment() {
	// UV.x is a turn, UV.y is height in mm on the machined parts.
	float px = max(0.001, length(fwidth(p)));
	float a = stain(p * 0.061);
	float b = stain(p * 0.38);
	float film = smoothstep(0.33,0.88,a * 0.75 + b * 0.25);
	float turned = sin((length(p.xz) * 0.63 + p.y) * 14.0) * (1.0-smoothstep(0.07,0.42,px));
	float texture_amount = 0.029 * turned + 0.064*(b-0.5);
	float lightness = 0.99 - 0.34 * film + texture_amount;
	if (pierced) {
		vec2 slot = vec2((fract(UV.x * 36.0) - 0.5) * 5.6, max(0.0, abs(UV.y-147.0)-1.72));
		if (length(slot) < 1.34) discard;
	}
	if (knurl) {
		float flute = sin(2.0*PI*UV.x*42.0) * (1.0 - smoothstep(0.3, 1.3, px));
		lightness *= 0.81 + 0.18 * flute;
	}
	// Account for the reservoir overhanging the foot and the burner shielding
	// the top of the reservoir. The light itself retains its original energy.
	float foot = 1.0-smoothstep(34.0,80.0,p.y);
	float rim = smoothstep(24.0,62.0,length(p.xz));
	float visibility = mix(0.26+0.39*rim,0.08+0.10*rim,foot);
	ALBEDO = alloy * lightness * (0.38+visibility);
	AO = 0.42+0.58*visibility;
	AO_LIGHT_AFFECT = 0.82;
	METALLIC = metal - 0.08 * film;
	ROUGHNESS = clamp(finish + 0.105 * film + texture_amount * 0.41,0.19,0.72);
	SPECULAR = 0.43;
	if (handled) {
		// Uneven oxide on sheltered surfaces. The raised bead, rolled edge
		// and the outside of the adjuster stay bright from frequent handling.
		float pits = stain(p * 1.28);
		float rubbed = smoothstep(0.25,0.78,stain(p*vec3(0.033,0.19,0.033)));
		float wear = clamp((0.44*a+0.26*b+0.30*pits-0.25)*1.9,0.0,1.0);
		float ridge = (finish<0.20 || knurl) ? 1.0 : 0.0;
		float dirt = clamp(0.35+0.89*wear-0.54*ridge-0.27*rubbed,0.0,1.0);
		float seam = 0.0;
		if (font) {
			// Scribed lines above and below the soldered joint. Fade as
			// their projected width drops below a pixel.
			float gap = abs(abs(p.y-89.0)-4.8);
			seam = (1.0-smoothstep(0.23,0.65+0.32*px,gap))*(1.0-smoothstep(1.1,2.7,px));
			dirt = min(1.0,dirt+0.42*(1.0-rim)+0.36*seam);
		}
		vec3 oxide = mix(vec3(0.30,0.175,0.083),vec3(0.085,0.128,0.086),
				smoothstep(0.63,0.83,wear)*smoothstep(0.46,0.88,b));
		float glint = 0.90+0.10*turned+0.23*(pits-0.5);
		ALBEDO = mix(alloy*vec3(0.72,0.77,0.84),oxide*0.34,dirt)*glint*(1.0-0.55*seam);
		ROUGHNESS = clamp(finish+0.072+0.22*dirt-0.05*ridge+0.09*(pits-0.5),0.22,0.67);
		METALLIC = mix(metal,0.39,dirt*dirt);
		SPECULAR = 0.28;
		AO = 0.43+0.51*visibility;
	}
}
