shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://art/highrise/reflections.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 edge=min(UV,1.-UV);
	float rim=1.-smoothstep(0.,.009,min(edge.x,edge.y));
	float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	vec3 reflection=skyline(world,reflect(ray,vec3(0,0,1)));
	ALBEDO=mix(reflection,vec3(.51,.69,.76),rim);
	ALPHA=.16+fresnel*.4+rim*.42;
}
