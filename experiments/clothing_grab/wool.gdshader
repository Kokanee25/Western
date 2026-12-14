shader_type spatial;
render_mode cull_disabled;
// Test panel only. CUSTOM0 belongs to wounds in Western and remains untouched.
uniform vec3 gather_origin;
uniform vec3 pull;
uniform float amount;
uniform float tension_amp;
uniform float lag;
uniform float recovery_age;
uniform float recover_start;
uniform float recovery_s;
void vertex(){
	vec3 p = VERTEX - gather_origin;
	vec4 f = CUSTOM2;
	float k = amount;
	if (recovery_age >= 0.0) {
		k = recover_start * 0.22 * (1.0 - smoothstep(0.0,recovery_s*(1.0+f.w),recovery_age));
	}
	float fold=f.y*(tension_amp*sin(p.y*260.0+p.x*90.0+pull.x*65.0)+lag*sin(p.x*104.0-p.y*83.0));
	VERTEX += CUSTOM1.xyz*k+pull*f.x+vec3(0.,0.,fold);
}
void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=faceforward(n,-VIEW,n);
	ALBEDO=vec3(0.042,0.059,0.063);
	ROUGHNESS=.82;
}
