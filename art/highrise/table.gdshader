shader_type spatial;
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 foot_left;
uniform vec3 foot_right;
varying vec3 p;
varying vec3 n;
void vertex(){ p=VERTEX; n=abs(NORMAL); }
void fragment(){
	vec2 uv=vec2(n.x>.5?p.z:p.x,n.y>.5?p.z:p.y)/1.42+.5;
	ALBEDO=texture(boards,uv).rgb*vec3(.57,.52,.46);
	NORMAL_MAP=texture(grain,uv).rgb;
	NORMAL_MAP_DEPTH=.67;
	float ao = min(distance(p.xz,foot_left.xy),distance(p.xz,foot_right.xy));
	AO = 1.0 - .82*(1.0-smoothstep(.0,.046,ao))*foot_left.z;
	ALBEDO *= AO;
	ROUGHNESS=.11+texture(wear,uv).r*.42;
}
