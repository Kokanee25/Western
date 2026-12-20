shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Five depth-tested slices across the aperture. The moving edges and width
// come from the actual board cross sections, in door coordinates.
uniform sampler2D dust_field : repeat_enable, filter_linear;
uniform float clock_s = 0.;
uniform float stir = 0.;
uniform float release = 1.;
uniform vec2 slope = vec2(0.56,-0.45);
varying vec3 room;
varying float ray_weight;
varying float openness;
varying float source_x;

void vertex(){
	float dist = UV.x;
	float mm = UV2.x;
	float lane = UV2.y;
	source_x = VERTEX.x;
	openness = clamp((mm-2.5)/26.,0.,1.);
	float spread = mm*.0005 + dist*(.013+.03*openness);
	VERTEX += vec3(slope*dist,dist);
	VERTEX.x += lane*spread;
	room=VERTEX;
	ray_weight=(1.-.75*lane*lane)*(.24+.76*smoothstep(.003,.03,mm*.001));
}
float edge(float x,float center,float radius){
	return 1.-smoothstep(.25*radius,radius,abs(x-center));
}
void fragment(){
	float y=UV.y;
	float d=UV.x;
	float k=openness;
	float bar=smoothstep(.048,.078,abs(y-1.064));
	float brace=smoothstep(.056,.149,abs(y-(.98-1.70*source_x)));
	float shade=bar*brace*smoothstep(.28,.48,y)*(1.-smoothstep(1.47,1.68,y));
	float slit=edge(y,.783,.053+.139*k);
	float wisps=edge(y,.609,.022+.032*k)*.38+edge(y,1.226,.054+.143*k)*.62;
	float fine=edge(y,.917,.016+.019*k)*.50+edge(y,1.323,.014+.036*k)*.29;
	float shafts=slit+wisps+fine+.056;
	float n=texture(dust_field,room.zy*vec2(1.11,1.64)+vec2(clock_s*.057,clock_s*.026)+room.x*.41).r;
	float f=texture(dust_field,vec2(d*2.4,y*10.8)+vec2(-clock_s*.12,clock_s*.037)).r;
	float clumps=.44+n*.74+f*.48;
	float dist=smoothstep(0.,.052,d)*exp(-d*1.54)*(1.-smoothstep(.79,1.48,d));
	float energy=(.015+.147*k)*ray_weight*shafts*shade*clumps*dist*(1.+stir*.47);
	ALBEDO=vec3(1.,.795,.49);
	ALPHA=energy*release;
}
