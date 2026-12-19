shader_type spatial;
render_mode cull_disabled;

// Yarn and woven borders stay in material coordinates as the cloth opens.
float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float yarn(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float ribbon(float d, float center, float halfwidth, float aa) {
	return 1.-smoothstep(halfwidth-aa,halfwidth+aa,abs(d-center));
}
void fragment(){
	vec2 p=UV*vec2(2.09,1.58);
	vec2 edge=min(UV,1.-UV)*vec2(2.09,1.58);
	float d=min(edge.x,edge.y);
	float footprint=max(length(dFdx(p)),length(dFdy(p)));
	float aa=clamp(footprint*.56,.00045,.011);
	float fiber=yarn(p*vec2(85.,485.))-.5;
	float warp=yarn(p*vec2(550.,40.))-.5;
	float fleck=yarn(p*710.)-.5;
	float nap=yarn(p*vec2(29.,22.))-.5;
	float twill=cos(6.28318*(p.x*178.+abs(fract(p.y*32.)-.5)*4.));
	float fine=1.-smoothstep(.0011,.0045,footprint);
	float weave=(.13*fiber+.105*warp+.11*fleck)*(.32+.68*fine)+.056*nap+.034*twill*fine;
	float line=edge.x+.0009*fiber;
	float band=ribbon(line,.078,.0185,aa)+ribbon(line,.113,.004,aa)+ribbon(line,.043,.004,aa);
	vec3 wool=vec3(.481,.468,.421);
	vec3 shade=mix(wool,vec3(.099,.145,.151),.92*clamp(band,0.,1.));
	shade=mix(shade,vec3(.349,.212,.121),ribbon(line,.129,.0018,aa)*.8);
	shade=mix(shade,vec3(.193,.190,.164),.69*(1.-smoothstep(.012-aa,.012+aa,d)));
	float stitch=ribbon(d,.009,.0011,aa)*smoothstep(-.35,.25,sin(930.*(p.x+p.y)));
	shade+=vec3(.21,.196,.171)*stitch;
	ALBEDO=shade*(1.+weave-.12*ribbon(d,.014,.001,aa));
	ROUGHNESS=.943;
	SPECULAR=.19;
	RIM=.23;
	RIM_TINT=.66;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
