shader_type spatial;
render_mode cull_disabled;
uniform bool stocking=false;
uniform float length_m;
varying vec2 weave;
void vertex(){
	weave=vec2(cos(UV.x*6.283185),sin(UV.x*6.283185));
}
void fragment(){
	float m=UV.y*length_m;
	float a=UV.x*6.283185;
	// The lining is the reverse of the same fabric. Trim is woven into the
	// original cuff, never applied to the moving fold.
	float stripe=cos(a*16.)*.04+cos(m*540.)*.025;
	vec3 outer=stocking?vec3(.21,.106,.137):vec3(.435,.027,.09);
	vec3 lining=stocking?vec3(.41,.215,.239):vec3(.588,.094,.176);
	vec3 color=mix(outer,lining,smoothstep(.35,.65,COLOR.r));
	float fillet=.034+.0025*cos(12.*a);
	float braid=1.-smoothstep(.0016,.0031,abs(m-.006));
	braid=max(braid,1.-smoothstep(.0013,.0027,abs(m-fillet)));
	braid=max(braid,step(.86,abs(cos(12.*a+m*110.)))*step(.010,m)*step(m,.020)*.8);
	if(m<fillet)color*=.61;
	float seam=1.-smoothstep(.0007,.0025,abs(UV.x-.25));
	color*=1.+stripe-seam*.32;
	ALBEDO=mix(color,vec3(.88,.51,.18),braid);
	METALLIC=.08+.48*braid;
	ROUGHNESS=stocking?.59:.414;
	RIM=.28;
	RIM_TINT=.7;
	if(stocking){
		// Interpolate the material angle around the seam, including the
		// last strip of triangles. Keep the trim on the actual welt.
		float phi=atan(weave.y,weave.x);
		float layer=smoothstep(.13,.94,COLOR.r);
		float ridge=COLOR.g;
		float welt=1.-smoothstep(.033,.035,m+.0017*cos(14.*phi));
		float toe=smoothstep(.071,.074,length_m-m);
		float heel=1.-smoothstep(.031,.040,abs(length_m-m-.212)+.032*(1.+cos(phi)));
		float grazing=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		float reinforce=max(1.-toe,heel);
		// Denser dye in the overlap and at the reinforced heel and toe.
		vec3 nylon=mix(vec3(.393,.265,.237),vec3(.125,.047,.083),.64*grazing+.37*reinforce);
		vec3 turned=mix(vec3(.193,.071,.103),vec3(.391,.184,.238),.20+.75*ridge);
		vec3 knit=mix(nylon,turned,layer);
		float rib=cos(104.*phi)*(.85+.15*cos(940.*m));
		float back_seam=(1.-smoothstep(.009,.043,abs(weave.y)))*step(.0,-weave.x);
		knit*=1.+.077*rib-.35*back_seam;
		knit=mix(knit,vec3(.116,.034,.061)+.049*COLOR.b,welt);
		float scallop=.033+.0017*cos(14.*phi);
		float trim=max(1.-smoothstep(.0014,.0028,abs(m-.004)),1.-smoothstep(.0016,.0029,abs(m-scallop)));
		float diamond=abs(abs(sin(phi*14.))-.93+abs(m-.018)*100.);
		trim=max(trim,.84*(1.-smoothstep(.14,.31,diamond)));
		ALBEDO=mix(knit,vec3(.94,.58,.231),trim);
		METALLIC=.035+.38*trim;
		ROUGHNESS=.51+.09*layer-.19*trim;
		SPECULAR=.36;
		RIM=.17;
	}else{
		float turn = smoothstep(.15,.55,COLOR.r)*(1.-smoothstep(.55,.98,COLOR.r));
		float nap = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
		float glint = .5+.5*cos(a*12.+m*220.);
		ALBEDO *= mix(vec3(.94,.76,.78),vec3(.99,.94,.90),COLOR.r);
		ALBEDO += vec3(.12,.038,.055)*nap;
		ALBEDO *= 1.-.24*turn;
		ROUGHNESS = mix(.37+.093*COLOR.r,.29+.06*glint,braid);
		SPECULAR = .44;
		RIM = .18;
	}
}
