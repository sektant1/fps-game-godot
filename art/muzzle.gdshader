shader_type spatial;
render_mode blend_add, unshaded, fog_disabled, cull_disabled, depth_draw_never;
uniform float energy;
uniform float phase;
void fragment() {
	vec2 xy = 2.0*UV-1.0;
	float angle = atan(xy.y,xy.x) + phase;
	float r = length(xy);
	float petals = pow(max(0.0,cos(5.0*angle + .46*sin(8.0*angle))),5.0);
	float rim = 0.16 + .43*petals + .045*sin(angle*14.0+phase);
	float fire = 1.0 - smoothstep(.0,rim,r);
	float halo = exp(-4.8*r*r);
	ALBEDO = vec3(1.0,.33,.045)*(.54*halo+fire) + vec3(1.0,.89,.58)*exp(-46.0*r*r)*3.0;
	ALPHA = energy * (1.0-smoothstep(.72,1.0,r));
}
