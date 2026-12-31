shader_type spatial;
render_mode unshaded;
#include "res://art/highrise/reflections.gdshaderinc"

varying vec3 pos;
varying vec3 face;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = NORMAL;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = vec2(abs(face.x) > 0.5 ? pos.z : pos.x, pos.y) / vec2(1.75, 3.4);
	vec2 f = fract(uv);
	vec2 cell = floor(uv) + floor(dot(pos,face)+0.3);
	float id = hash(cell);
	float suite = hash(floor(cell/vec2(3.,1.)));
	float pane = step(.055,f.x)*step(f.x,.955)*step(.19,f.y)*step(f.y,.92);
	vec3 ray = normalize(pos-CAMERA_POSITION_WORLD);
	vec3 mirror = skyline(pos, reflect(ray,face));
	float streak = hash(vec2(floor(uv.x*42.),cell.y));
	float slats = mix(.58,1.,smoothstep(.1,.25,fract(f.y*13.0)));
	float shade = mix(1.,slats*.68,step(1.-id*.78,f.y));
	float ceiling = smoothstep(.74,.85,f.y)*.65;
	float curtain = .38+.62*smoothstep(.05,.32,f.x)*smoothstep(.04,.23,1.-f.x);
	vec3 light = mix(vec3(.51,.71,.81),vec3(1.,.66,.37),step(.48,suite));
	float lit = smoothstep(.64,.76,suite*.64+id*.36);
	vec3 interior = light*lit*(.33+ceiling+.14*id)*shade*curtain;
	vec3 frame = vec3(.065,.076,.088)*(.6+.45*streak+.33*id);
	frame *= .36+.64*smoothstep(.0,.04,f.y);
	frame += vec3(.14,.16,.18)*(1.-smoothstep(.0,.014,abs(f.y-.175)));
	vec3 glass = mirror*(.43+.34*streak+.22*id)+interior;
	glass *= .66+.34*smoothstep(.0,.2,abs(f.x-.49));
	ALBEDO = mix(frame,glass,pane)*(1.-.67*abs(face.y));
}
