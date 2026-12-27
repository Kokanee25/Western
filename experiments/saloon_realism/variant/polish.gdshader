shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float board_seed = 0.0;
varying vec3 local;
varying vec3 n;

void vertex() {
	local = VERTEX;
	n = NORMAL;
}

float ring(vec2 delta, float radius, float scuff) {
	float px = length(fwidth(delta));
	float edge = abs(length(delta)-radius+0.0018*(scuff-0.5));
	return (1.0-smoothstep(0.0007,0.0024+px,edge))*(1.0-smoothstep(0.003,0.014,px));
}

void fragment() {
	// Five oak staves run lengthwise. A separate moulded nosing takes most
	// of the contact with sleeves. The material follows the full roundover.
	float z = local.z + max(0.0,1.095-local.y)*smoothstep(0.44,0.5,local.z);
	vec2 uv = vec2(local.x,z);
	float k = floor((z+0.34)/0.1615);
	vec2 scan = uv * vec2(0.89,1.43) + vec2(0.093,0.244)*k+vec2(board_seed,0.211);
	vec3 timber = texture(oak,scan).rgb;
	float scuff = texture(grain,scan*vec2(0.32,0.81)).r;
	float tooth = texture(grain,scan*1.32).r;
	float px = max(fwidth(z),0.00001);
	float line = abs(fract((z+0.34)/0.1615+0.5)-0.5)*0.1615;
	float seam = (1.0-smoothstep(0.00025,0.0008+px,line))*min(1.0,0.001/px);
	float rubbed = smoothstep(0.275,0.50,z+0.07*(scuff-0.5));
	float figure = sin(local.x*5.3+sin(z*9.61)+tooth*1.5);
	vec3 stain = mix(vec3(0.365,0.174,0.084),vec3(0.64,0.35,0.17),rubbed);
	vec3 wood = timber * stain * (0.86+0.058*figure+0.09*cos(k*2.71)+0.39*scuff);
	float marks = ring(uv-vec2(-0.53,0.187),0.034,scuff);
	marks += ring(uv-vec2(-0.495,0.177),0.035,tooth)*0.5;
	marks += ring(uv-vec2(0.82,0.23),0.029,scuff);
	marks += 0.62*ring(uv-vec2(-1.124,0.038),0.04,tooth);
	marks *= smoothstep(0.12,0.61,tooth);
	float edge = min(abs(z-0.411),abs(z-0.426));
	float border = (1.0-smoothstep(0.001,0.0016+px,edge))*min(1.0,0.003/px);
	ALBEDO = mix(wood*(1.0-0.5*seam+0.39*marks), vec3(0.51,0.27,0.069),border);
	ROUGHNESS = clamp(0.27+tooth*0.18+seam*0.34+marks*0.25-0.09*rubbed,0.23,0.71);
	SPECULAR = 0.36;
	METALLIC = border*0.76;
	// Small variations in the finish break up the long specular reflection.
	NORMAL = normalize(NORMAL + vec3(dFdx(tooth),-dFdy(tooth),0.0)*0.32);
}
