shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float zoom;
uniform float shock;
uniform float exposure;
uniform float clock_time;

void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	float wide = 1.0;
	vec2 sensor = q * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r2 = dot(sensor, sensor);
	// Compress the periphery while keeping the sight axis and horizon centered.
	vec2 uv = 0.5 + q * (1.0 + wide * (0.125 * min(r2,1.15) - 0.112));
	vec2 fringe = q * SCREEN_PIXEL_SIZE * wide * (1.9 * r2 + shock);
	vec3 col = texture(frame,uv).rgb;
	col.r = texture(frame,uv + fringe).r;
	col.b = texture(frame,uv - fringe).b;
	vec2 smear = vec2(0.25,1.0) * SCREEN_PIXEL_SIZE * shock * (1.0 + 3.0*r2);
	col = mix(col, texture(frame,uv+smear).rgb, shock * 0.24);
	float luma = dot(col,vec3(.2126,.7152,.0722));
	col = mix(vec3(luma), col, 0.89);
	col = (col - 0.24) * 1.06 + 0.25;
	col *= 1.0 + shock * 0.16 - exposure * 0.13;
	col *= 1.0 - wide * (0.32 * smoothstep(0.12,1.02,r2) + 0.56 * smoothstep(.85,1.06,r2));
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.00584)) + floor(clock_time*30.0)*.017));
	col += (grain-.5)*(.022 + .013*(1.0-zoom))*(1.0-luma);
	COLOR = vec4(col,1.0);
}
