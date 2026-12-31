shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec3 bary = vec3(UV, 1.0 - UV.x - UV.y);
	vec3 pixels = bary / max(fwidth(bary),vec3(0.00001));
	float edge = 1.0 - smoothstep(0.0, 1.1, min(pixels.x,min(pixels.y,pixels.z)));
	float glint = pow(abs(dot(NORMAL, normalize(VIEW + vec3(.45,.6,0.0)))), 24.0);
	float fade = 1.0 - smoothstep(0.68,1.35,UV2.y);
	ALBEDO = mix(vec3(.32,.63,.82), vec3(.92,.99,1.0), max(edge,glint));
	ALPHA = fade * (0.09 + 0.58 * edge + 0.33 * glint);
}
