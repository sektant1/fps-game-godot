shader_type spatial;
uniform vec3 dye : source_color;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment(){
	vec2 p=local.xy+local.z*vec2(.67,-.42);
	vec2 thread=p*1550.;
	float lod=1.-smoothstep(.7,4.,length(fwidth(thread)));
	float weave=sin(thread.x+sin(thread.y))*cos(thread.y)*lod;
	float lint=fract(52.982*fract(dot(floor(p*580.),vec2(.06711,.00584))))-.5;
	float folds=sin(89.*local.y+sin(p.x*29.)*1.7+sin(local.z*36.));
	float wear=smoothstep(.45,1.,abs(NORMAL.y));
	ALBEDO=dye*(.87+.06*weave+.077*folds+.15*lint+.12*wear);
	ROUGHNESS=.84-.08*wear+.05*weave;
	RIM=.18;
	RIM_TINT=.76;
}
