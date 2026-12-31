// Distant glass towers reflected in an elevation, with a different
// horizon for each face. Keep the virtual buildings behind the viewer.
vec3 skyline(vec3 p, vec3 ray) {
	vec3 distant = p + ray * (58.0 / max(.28, max(abs(ray.z),abs(ray.x))));
	vec2 grid = vec2(distant.x + distant.z, distant.y) / vec2(2.6,3.7);
	vec2 f = fract(grid);
	float id = fract(52.982 * fract(dot(floor(grid), vec2(.06711,.00584))));
	float windows = smoothstep(.04,.15,f.x) * smoothstep(.21,.32,f.y)
		* (1.0-smoothstep(.81,.93,f.y)) * step(.68,id);
	vec3 tint = mix(vec3(.22,.47,.69),vec3(.97,.56,.24),step(.88,id));
	vec3 glow = vec3(.06,.12,.19) + tint * windows * .49;
	glow += vec3(.79,.09,.29) * exp(-abs(mod(grid.x,12.)-6.)*4.);
	return glow;
}
