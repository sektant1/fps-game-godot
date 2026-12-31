shader_type spatial;
#include "res://art/highrise/reflections.gdshaderinc"
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 ray = normalize(world-CAMERA_POSITION_WORLD);
	vec2 p = world.xz;
	float ripples = fract(52.982 * fract(dot(floor(p*vec2(4.,23.)),vec2(.06711,.00584))));
	float wet = .58+.24*sin(p.x*1.25+sin(p.y*.46))+.12*sin(p.y*2.1);
	vec3 refl = reflect(ray,normalize(vec3((ripples-.5)*.04,1.,.025*sin(18.*p.y))));
	vec3 back = skyline(world,refl);
	vec2 lamp = p - ray.xz*5.4/min(-.2,ray.y);
	float lane = min(abs(lamp.y+59.),abs(lamp.y+78.));
	float light = exp(-abs(mod(lamp.x+4.5,9.)-4.5)*1.95-lane*.53);
	ALBEDO = vec3(.055,.065,.071)*(.8+.38*ripples);
	EMISSION = (back*.51+vec3(1.,.62,.33)*light)*wet*(.61+.54*ripples);
	ROUGHNESS = .56-.42*wet;
}
