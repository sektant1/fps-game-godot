shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform bool flame = false;
varying float variation;
float hash(vec2 q) {
	vec3 p=fract(q.xyx*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex() {
	variation=fract(float(INSTANCE_ID)*.618+MODEL_MATRIX[3].x*.08);
	vec3 center=MODELVIEW_MATRIX[3].xyz;
	vec3 scale3=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX=mat4(vec4(scale3.x,0,0,0),vec4(0,scale3.y,0,0),vec4(0,0,1,0),vec4(center,1));
}
void fragment(){
	vec2 p=2.*UV-1.;
	vec2 flow=p*2.4+vec2(variation*17.,TIME*(flame?4.3:.52));
	float warp=noise(flow);
	float n=.56*warp+.29*noise(flow*2.17+warp)+.15*noise(flow*4.51);
	if(flame){
		float y=1.-UV.y;
		float x=p.x+.19*y+(.5-warp)*y*.79;
		float heat=1.-abs(x)*1.24-y*1.18+.78*(n-.39);
		ALBEDO=mix(vec3(1.,.094,.006),vec3(1.55,.96,.29),smoothstep(.25,.88,heat));
		ALPHA=COLOR.a*smoothstep(.02,.34,heat)*smoothstep(.0,.1,y)*(1.-smoothstep(.72,1.,y));
	}else{
		float density=clamp(1.-dot(p,p),0.,1.);
		ALBEDO=COLOR.rgb*(.69+.6*n);
		ALPHA=COLOR.a*density*density*smoothstep(.12,.79,n);
	}
}
