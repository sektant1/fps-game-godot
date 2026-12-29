shader_type spatial;
// District order is x first, then z, with 28 metre blocks.
uniform vec4 signs[81];
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
void fragment(){
 vec2 p=wp.xz;
 vec2 a=abs(mod(p+14.,28.)-14.);
 float lane=min(a.x,a.y);
 float t=a.x<a.y?p.y:p.x;
 float grain=hash(floor(p*54.));
 float rough=hash(floor(p*4.));
 vec3 col=mix(vec3(.045,.069,.10),vec3(.09,.12,.16),smoothstep(4.4,6.0,lane));
 col*=.8+grain*.34+rough*.12;
 col*=1.-.27*(1.-smoothstep(.0,.38,abs(abs(lane-2.5)-.82)));
 float mark=1.-smoothstep(.048,.06,abs(lane-.115));
 if(max(a.x,a.y)<5.)mark=0.;
 if(abs(lane-4.65)<.105&&mod(t,3.)<1.95)mark=1.;
 if(lane>3.65&&lane<4.45&&mod(t+lane,.85)<.32&&max(a.x,a.y)>10.)mark=.7;
 if(lane<4.5&&abs(max(a.x,a.y)-5.9)<.46&&mod(lane,.9)<.48)mark=.6;
 col=mix(col,vec3(.94,.42,.105),mark*smoothstep(.04,.27,grain+rough*.18));
 ALBEDO=col;
 // Extend the view ray below the road to the mirrored awning height.
 vec2 ray=p-CAMERA_POSITION_WORLD.xz;
 vec2 mirror=p+ray*3.2/max(CAMERA_POSITION_WORLD.y,.35);
 float detail=1.-smoothstep(9.,36.,length(ray));
 float ripple=hash(floor(p*vec2(6.,38.)+vec2(0.,TIME*2.)));
 mirror+=(vec2(rough,ripple)-.5)*vec2(1.4,3.6)*detail;
 vec2 cell=clamp(floor(mirror/28.),vec2(-4.),vec2(4.));
 vec2 center=cell*28.+14.;
 vec2 delta=abs(mirror-center+vec2(0.,sign(center.y)*6.52));
 vec3 neon=signs[int(cell.x+4.)*9+int(cell.y+4.)].rgb;
 float strip=(1.-smoothstep(4.,6.,delta.x))*exp(-delta.y*.85);
 float wet=.5+.25*sin(p.x*1.8+sin(p.y*2.))+.25*sin(p.y*3.+p.x);
 float sheen=strip*(.23+.52*wet)*(.64+.36*ripple)*detail;
 EMISSION=neon*sheen*(1.-mark*.7)+vec3(.025,.055,.085)*wet;
 ROUGHNESS=mix(.48,.17,wet)+grain*.08;
}
