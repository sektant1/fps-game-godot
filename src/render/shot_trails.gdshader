shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 wind;
varying vec3 path;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

void vertex() {
	path = VERTEX;
	float age = UV2.x;
	vec2 p = path.xz + path.y * vec2(0.6, -0.8);
	vec2 eddy = vec2(field(p * 1.6 + age), field(p * 2.3 - age)) - 0.5;
	VERTEX += wind * age * age * 0.34;
	VERTEX.xy += age * vec2(0.0, 0.29) + eddy * (0.006 + 0.44 * age);
}

void fragment() {
	float age = UV2.x;
	vec2 p = path.xz + path.y * vec2(0.6, -0.8);
	float coarse = field(p * 2.3 + vec2(age, -age));
	float fine = field(p * 8.0 + vec2(UV.y * 2.0, age * 3.0));
	float curl = (coarse - 0.5) * 0.65 + (fine - 0.5) * 0.32;
	float d = UV.y - curl;
	float density = exp(-d * d * (12.0 - 7.0 * age)) * (0.18 + 0.55 * coarse + 0.27 * fine);
	density *= 1.0 - smoothstep(0.65, 1.0, abs(UV.y));
	ALBEDO = mix(vec3(0.54, 0.58, 0.65), vec3(0.94, 0.91, 0.85), fine);
	ALPHA = density * 0.52 * UV2.y * (1.0 - smoothstep(0.0, 1.0, age))
		* smoothstep(0.33, 1.18, length(VERTEX));
}
