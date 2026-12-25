shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Use the imported UVs, colour, occlusion and metal mask. The exterior
// enamel and spun brass wear differently along the rolled lower edge.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform bool enamel;
uniform bool frame;
uniform bool wall;
uniform bool reservoir;
varying vec3 mm;

float speck(vec3 p) {
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.zxy+31.32);
	return fract((p.x+p.y)*p.z);
}

float patches(vec3 p) {
	vec3 a=floor(p);
	vec3 t=smoothstep(vec3(0.0),vec3(1.0),fract(p));
	vec3 d=vec3(1.0,0.0,0.0);
	return mix(mix(mix(speck(a),speck(a+d.xyy),t.x),
			mix(speck(a+d.yxy),speck(a+d.xxy),t.x),t.y),
		mix(mix(speck(a+d.yyx),speck(a+d.xyx),t.x),
			mix(speck(a+d.yxx),speck(a+d.xxx),t.x),t.y),t.z);
}

void vertex() {
	mm = VERTEX*1000.0;
}

void fragment() {
	vec3 source = texture(pigment,UV).rgb;
	vec3 props = texture(orm,UV).rgb;
	float broad = patches(mm*0.043);
	float grain = patches(mm*0.36);
	float spots = patches(mm*1.0);
	float marks = 0.48*broad+0.32*grain+0.20*spots;
	float oxide = smoothstep(0.34,0.80,marks);
	float line = abs(abs(mm.y-(wall ? 90.0 : 214.0))-6.0);
	float seam = reservoir ? 1.0-smoothstep(0.3,1.42,line) : 0.0;
	vec3 old = mix(vec3(0.128,0.060,0.024),vec3(0.047,0.081,0.057),
			smoothstep(0.63,0.77,marks));
	vec3 brass = mix(source*vec3(0.65,0.59,0.49),old,0.25+0.64*oxide);
	ALBEDO = brass*(1.0-0.64*seam)*(frame ? 0.49 : 1.0);
	ROUGHNESS = clamp(props.g*0.60+0.15+0.25*oxide+0.10*(spots-0.5),0.29,0.70);
	METALLIC = mix(props.b,0.46,0.61*oxide);
	AO = props.r;
	AO_LIGHT_AFFECT = 0.6;
	SPECULAR = 0.38;
	if (enamel) {
		float h = mm.y-297.0;
		float lip = 1.0-smoothstep(2.4,3.6,h);
		float stripe = 1.0-smoothstep(0.38,0.99,abs(h-10.0));
		float edge = 1.0-smoothstep(0.0,24.0,min(h,173.0-h));
		float scuff = smoothstep(0.72,0.81,marks+0.12*edge);
		float gold = max(max(lip,0.67*stripe),scuff);
		vec3 paint = mix(source,vec3(0.021,0.083,0.037),0.48)*(0.76+0.36*marks);
		vec3 exposed = mix(vec3(0.40,0.22,0.074),old,oxide);
		ALBEDO = mix(paint,exposed,gold);
		ROUGHNESS = 0.265+0.14*marks+0.16*scuff;
		METALLIC = mix(0.06,0.77,gold);
	}
}
