shader_type spatial;
render_mode cull_disabled;
uniform bool pullover=false;
varying vec2 grain;
void vertex(){
	grain=vec2(cos(UV.x*6.283185),sin(UV.x*6.283185));
}
float line(float x,float at,float width){
	return 1.-smoothstep(width,width+.003,abs(x-at));
}
void fragment(){
	float a=atan(grain.y,grain.x);
	float h=UV.y;
	float sleeve=smoothstep(.2,.8,COLOR.r);
	float border=min(h,1.-h);
	float cuff=mix(border,1.-h,sleeve);
	float piping=max(line(cuff,.018,.004),line(cuff,.081,.003));
	float trim=1.-smoothstep(.077,.089,cuff+.005*cos(22.*a));
	float motif=abs(cos(a*18.))+.035;
	float lace=line(cuff,.030+motif*.035,.004);
	float band=max(piping,lace);
	float placket=pullover?0.:(1.-smoothstep(.021,.026,min(UV.x,1.-UV.x)))*(1.-sleeve);
	float stitch=pullover?0.:line(min(UV.x,1.-UV.x),.022,.0005)*(1.-sleeve);
	vec3 silk=pullover?vec3(.075,.298,.325):vec3(.908,.777,.584);
	vec3 lining=pullover?vec3(.034,.166,.202):vec3(.673,.432,.313);
	float rib=.016*sin(123.*a+2.*sin(h*15.))+.009*sin(410.*h);
	vec3 main=mix(silk,lining,.27*placket+.76*trim);
	main*=1.+rib+.025*sin(a*15.+h*3.);
	vec3 thread=pullover?vec3(.99,.71,.31):vec3(.48,.194,.084);
	float gold=max(band,stitch);
	if (!pullover) {
		// Paired running stitches, fine scalloped braid and a darker
		// silk facing follow the same UVs through the release.
		float dist=min(UV.x,1.-UV.x);
		float dash=smoothstep(-.32,.15,cos(356.*h));
		float seam=line(dist,.003,.00085)*dash;
		float wave=.031+.003*sin(100.*h);
		float braid=line(dist,wave,.00042)*.72;
		float facing=(1.-sleeve)*smoothstep(.012,.029,dist);
		float piping2=line(dist,.026,.00045)*dash;
		gold=max(gold,(1.-sleeve)*max(max(seam,piping2),braid));
		main*=1.-.17*facing*(1.-smoothstep(.027,.034,dist));
		main*=1.-.08*cos(300.*dist)*placket;
		main*=.94+.04*smoothstep(.3,.75,h);
	}
	ALBEDO=mix(main,thread,gold);
	ROUGHNESS=mix(.46,.32,gold);
	METALLIC=.035+.36*gold;
	SPECULAR=.33;
	RIM=.24;
	RIM_TINT=.64;
}
