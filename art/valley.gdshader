shader_type spatial;
varying vec3 world;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.54);}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world.xz;
	float wet=noise(p*.8)*.6+noise(p*2.1)*.4;
	float track=abs(abs(p.x+noise(p*.3)*.38)-1.1);
	float dirt=smoothstep(1.9,4.4,abs(p.x)+wet*1.4);
	float grain=hash(floor(p*90.));
	vec3 c=mix(vec3(.125,.098,.074),vec3(.048,.073,.049),dirt);
	c*=.52+noise(p*12.)*.34+wet*.37+grain*.26;
	c*=.65+.35*smoothstep(.05,.34,track);
	ALBEDO=c;
	ROUGHNESS=.9-.72*smoothstep(.54,.68,wet)*(1.-dirt);
}
