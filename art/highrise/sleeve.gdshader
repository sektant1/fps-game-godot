shader_type spatial;

varying vec3 cloth;
void vertex() {
	cloth = VERTEX;
	float t = VERTEX.y + 0.5;
	float theta = atan(VERTEX.z, VERTEX.x);
	float folds = sin(t*33.0 + sin(theta*2.0)*1.8 + 1.0*sin(t*16.0));
	VERTEX.xz *= 1.0 + 0.05*folds + 0.027*sin(t*72.0+theta*3.0);
}
void fragment() {
	float theta = atan(cloth.z,cloth.x);
	float t = cloth.y + .5;
	float ridge = sin(33.0*t + 1.8*sin(theta*2.0) + sin(16.0*t));
	float seam = 1.0 - smoothstep(.02,.052,abs(sin(theta+0.3)));
	float weave = fract(52.982*fract(dot(floor(cloth.xy*vec2(1100.,2900.)),vec2(.06711,.00584))));
	vec3 fabric = mix(vec3(.114,.134,.127),vec3(.19,.21,.195),ridge*.5+.5);
	ALBEDO = fabric*(.88+.2*weave)*(1.0-.42*seam);
	ROUGHNESS = .86;
}
