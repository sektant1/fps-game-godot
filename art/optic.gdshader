shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform float focus;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	vec2 q = p + VIEW.xy * .54;
	vec3 glass = mix(vec3(.015,.026,.038),vec3(.10,.21,.24),smoothstep(-.4,.6,q.y));
	glass += vec3(.24,.13,.05)*exp(-abs(q.y+.22*q.x-.1)*8.);
	glass += vec3(.12,.25,.27)*pow(max(0.,1.-length(q-vec2(-.28,.48))),6.);
	glass += vec3(.08,.13,.12)*smoothstep(.62,.9,r);
	vec3 scene = texture(view,0.5 + p*(0.49 + 0.01*r*r)).rgb;
	scene *= vec3(.965,1.01,1.015);
	float edge = smoothstep(.72,1.,r);
	scene *= 1.0 - 0.65 * edge;
	scene += glass * (0.05 + edge * 0.17);
	// Etched reticle in lens coordinates; its center stays on the optical axis.
	vec2 a = abs(p);
	float pix = max(fwidth(p.x),0.001);
	float axis = min(a.x,a.y);
	float along = max(a.x,a.y);
	float tick = abs(fract(along/.09+.5)-.5)*.09;
	float width = mix(.003,.014,smoothstep(.62,.65,along));
	float line = 1.0-smoothstep(width,width+pix,axis);
	float marks = (1.0-smoothstep(.002,.002+pix,tick))*step(axis,.024)*step(along,.60);
	scene = mix(scene,vec3(.018,.016,.014),max(line,marks)*smoothstep(.017,.024,r));
	scene = mix(scene,vec3(1.,.21,.055),1.0-smoothstep(.006,.006+pix,r));
	ALBEDO = mix(glass,scene,focus)*(1.0-.72*smoothstep(.95,1.,r));
}
