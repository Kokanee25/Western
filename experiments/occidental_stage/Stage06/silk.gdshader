shader_type spatial;
render_mode cull_disabled;
uniform bool stocking=false;
uniform float length_m;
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
	if(!stocking){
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
