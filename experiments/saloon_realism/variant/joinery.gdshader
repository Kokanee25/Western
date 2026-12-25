shader_type spatial;
// The saloon's intact chair and table draw batches are in their own prop space.
// Use the kit's dimensions in metres so the nap, inlay and grain follow the piece.
uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oak_rough : filter_linear_mipmap, repeat_enable;
uniform bool baize;
uniform bool table;
varying vec3 p;
varying vec3 face;
varying flat vec2 offset;
void vertex() {
	p = VERTEX;
	face = NORMAL;
	offset = fract(MODEL_MATRIX[3].xz * vec2(0.701, 0.318));
}

float stripe(float dist, float half_width, float px) {
	return 1.0 - smoothstep(half_width - px, half_width + px, abs(dist));
}

float tuft(vec2 id) {
	vec3 q = fract(id.xyx * vec3(0.1031,0.1030,0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wool(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(uv));
	return mix(mix(tuft(i),tuft(i+vec2(1,0)),f.x),
		mix(tuft(i+vec2(0,1)),tuft(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	float r = length(p.xz);
	float px = max(fwidth(r) * 0.6, 0.0002);
	float theta = atan(p.z, p.x + 0.00001);
	vec3 a = abs(face);
	if (baize) {
		// A shallow woven border and the faded crescents where players draw chips.
		vec2 cloth = p.xz + offset;
		float fine = 1.0 - smoothstep(0.001,0.003,px);
		float nap = 0.58*wool(cloth * 8.0) + 0.42*wool(cloth * 48.0);
		float fibre = mix(0.5, wool(cloth * vec2(531.0,384.0)), fine);
		float edge = smoothstep(0.48, 0.54, r);
		float lane = pow(abs(cos(theta * 2.0)), 7.0) * smoothstep(0.21, 0.48, r);
		float line = stripe(r - 0.488, 0.0028, px) + stripe(r - 0.498, 0.0013, px);
		float fade = 1.0 - smoothstep(0.004, 0.012, px);
		vec3 green = mix(vec3(0.011,0.046,0.040),vec3(0.045,0.128,0.073),clamp(0.29 + 0.32 * nap + 0.23 * lane,0.0,1.0));
		float water = stripe(length(p.xz-vec2(-0.24,0.19))-0.033,0.0021,px);
		green *= (1.0 - 0.45 * edge) * (0.79 + 0.42 * fibre) * (1.0 - 0.31 * water * nap);
		ALBEDO = mix(green,vec3(0.32,0.224,0.083),min(1.0,line)*fade*smoothstep(0.03,0.83,nap)*0.72);
		NORMAL = normalize(NORMAL + vec3(0.06 * fine * (fibre - 0.5), 0.0, 0.0));
		ROUGHNESS = 0.96 - 0.17 * lane;
		SPECULAR = 0.23;
		RIM = 0.12;
		RIM_TINT = 0.88;
	} else {
		bool rail = table && p.y > 0.70 && r > 0.535;
		bool seat = !table && abs(p.y - 0.45) < 0.019;
		bool crest = !table && p.y > 0.844 && p.z < -0.16;
		vec2 grain = vec2(p.y, a.x > a.z ? p.z : p.x);
		float touch = 0.0;
		float seam = 0.0;
		float inlay = 0.0;
		if (rail) {
			// Eight radial sections. Offset each stave and darken the mitre.
			float s = theta * 1.27323954;
			float u = fract(s);
			float d = a.y > 0.6 ? r : p.y;
			grain = vec2(u * 0.445, d + floor(s) * 0.124);
			seam = 1.0 - smoothstep(0.001,0.005,min(u,1.0-u)*0.445);
			touch = smoothstep(0.568,0.596,r) * smoothstep(0.742,0.766,p.y);
			float lip = a.y > 0.6 ? r - 0.549 : p.y - 0.741;
			inlay = stripe(lip,0.0023,px) * (1.0-smoothstep(0.003,0.010,px));
		} else if (seat || crest) {
			grain = vec2(p.x,seat ? p.z : p.y);
			touch = seat ? smoothstep(0.135,0.22,p.z) : smoothstep(0.885,0.915,p.y);
			if (crest && a.z > 0.8) {
				inlay = stripe(abs(p.y - 0.880)-0.023,0.0018,px) * (1.0-smoothstep(0.158,0.185,abs(p.x)));
			}
		} else {
			touch = 0.35 * smoothstep(0.62,0.88,p.y);
			seam = 1.0 - smoothstep(0.0,0.09,p.y);
		}
		vec2 uv = grain.yx / vec2(1.12,1.55) + offset;
		vec3 sample_oak = texture(oak,uv).rgb;
		float texture_r = texture(oak_rough,uv).r;
		float polish = clamp((0.45 + 0.82 * texture_r) * touch, 0.0, 1.0);
		vec3 stain = table ? vec3(0.23,0.18,0.15) : vec3(0.40,0.33,0.27);
		ALBEDO = mix(sample_oak * stain * (1.0 - 0.55 * seam),sample_oak * vec3(0.49,0.40,0.30),polish);
		ALBEDO = mix(ALBEDO,vec3(0.32,0.165,0.06),inlay * 0.62);
		ROUGHNESS = clamp(0.35 + 0.45 * texture_r - 0.22 * polish,0.30,0.78);
		SPECULAR = 0.34;
		CLEARCOAT = 0.19 + 0.23 * polish;
		CLEARCOAT_ROUGHNESS = 0.41 - 0.13 * polish;
	}
}
