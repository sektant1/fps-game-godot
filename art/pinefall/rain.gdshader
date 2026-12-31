shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform vec2 shelters[12];
uniform int count;
varying float fade;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	fade=smoothstep(.45,2.5,distance(center,CAMERA_POSITION_WORLD));
	if(center.y<4.7){
		for (int i=0;i<count;i++){
			vec2 delta=abs(center.xz-shelters[i]);
			if(delta.x<3.62 && delta.y<3.36) fade=0.;
		}
	}
}
void fragment(){
	ALBEDO=vec3(.58,.76,.9);
	ALPHA=.2*fade;
}
