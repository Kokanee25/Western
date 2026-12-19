shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wool : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color;
uniform float nap;
uniform sampler2D first_frame : filter_nearest, repeat_disable;
uniform sampler2D next_frame : filter_nearest, repeat_disable;
uniform int base_vertex;
uniform float phase;
varying vec3 position_view;
varying float occlusion;
void vertex(){
	int id=VERTEX_ID+base_vertex;
	ivec2 cell=ivec2(id%256,id/256);
	vec3 initial=VERTEX;
	VERTEX=mix(texelFetch(first_frame,cell,0).xyz,texelFetch(next_frame,cell,0).xyz,phase);
	position_view=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	occlusion=.91+.09*sin(4.*initial.y+initial.z*7.);
}
void fragment(){
	vec3 n=normalize(cross(dFdx(position_view),dFdy(position_view)));
	if(dot(n,VIEW)<0.) n=-n;
	NORMAL=n;
	vec3 col=texture(wool,UV).rgb*dye.rgb;
	ALBEDO=col*occlusion*vec3(1.29,1.21,1.13);
	ROUGHNESS=nap;
	SPECULAR=.26;
	RIM=.12;
	RIM_TINT=.56;
}
