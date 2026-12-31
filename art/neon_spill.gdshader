shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 tint : source_color;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float falloff = exp(-5.0 * d.x * d.x) * (1.0 - smoothstep(0.48, 1.0, d.y));
	ALBEDO = tint;
	ALPHA = 0.32 * falloff;
}
