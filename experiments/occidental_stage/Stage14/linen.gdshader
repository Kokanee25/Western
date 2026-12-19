shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 edge=min(UV,1.-UV)*vec2(2.24,1.56);
	float d=min(edge.x,edge.y);
	float hem=1.-smoothstep(.021,.025,d);
	float selvedge=1.-smoothstep(.0006,.0017,abs(d-.023));
	float stripe=1.-smoothstep(.0015,.0028,abs(edge.x-.045));
	float thread=.007*cos(825.*UV.y)+.006*sin(1160.*UV.x);
	float nap=.009*cos(180.*UV.x+2.1*sin(UV.y*47.));
	vec3 cotton=vec3(.57,.541,.474)*(1.+thread+nap-hem*.065);
	cotton=mix(cotton,vec3(.29,.265,.183),selvedge*.42);
	cotton=mix(cotton,vec3(.17,.265,.248),.64*stripe);
	ALBEDO=cotton;
	ROUGHNESS=.91;
	SPECULAR=.22;
	RIM=.14;
	RIM_TINT=.61;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
