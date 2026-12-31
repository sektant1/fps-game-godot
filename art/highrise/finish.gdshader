shader_type spatial;
uniform vec3 tint : source_color;
uniform float metal;
uniform float rough;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float micro = fract(52.982 * fract(dot(floor((p.xy+p.z*vec2(.47,1.7))*1900.),vec2(.06711,.00584))))-.5;
	float milling = sin(2700.*p.z+3.*sin(p.x*32.))*.5;
	float fade=1.-smoothstep(.0006,.003,length(fwidth(p)));
	float grain = (micro + milling*.22)*fade;
	float edge=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	ALBEDO=tint*(1.+grain*.19);
	METALLIC=metal;
	ROUGHNESS=clamp(rough+.09*grain,.12,.89);
	EMISSION=tint*.13+vec3(.034,.043,.058)*edge;
}
