shader_type spatial;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 stain : source_color;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 q=vec2(n.x>.5?p.z:p.x,n.y>.5?p.z:p.y);
	float row=floor(q.y*4.);
	float offset=fract(sin(row*36.7)*437.54);
	vec2 uv=q*vec2(.51,.78)+vec2(offset,0.);
	vec3 wood=texture(timber,uv).rgb;
	float edge=abs(fract(q.y*4.)-.5);
	float joint=smoothstep(.465,.5,edge)*(1.-smoothstep(.008,.04,fwidth(q.y)));
	ALBEDO=wood*stain*(1.38+offset*.32)*(1.-joint*.74);
	NORMAL_MAP=texture(grain,uv).rgb;
	NORMAL_MAP_DEPTH=.64;
	ROUGHNESS=.63+wood.g*.19;
}
