shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

void fragment() {
	bool head = UV.x > 0.5;
	vec2 offset = UV - vec2(2.0, 0.0);
	float r2 = head ? dot(offset, offset) : UV.y * UV.y;
	float taper = head ? 1.0 : smoothstep(-1.0, 0.0, UV.x);
	float core = exp(-r2 * (head ? 186.0 : 96.0));
	float halo = 0.62 * exp(-21.0 * r2) + 0.19 * exp(-4.8 * r2);
	ALBEDO = vec3(4.0, 2.9, 1.65) * core + vec3(1.0, 0.235, 0.022) * halo;
	ALPHA = UV2.y * taper * (1.0 - smoothstep(0.1, 1.0, UV2.x))
		* smoothstep(0.25, 1.2, length(VERTEX)) * (1.0 - smoothstep(65.0, 220.0, length(VERTEX)));
}
