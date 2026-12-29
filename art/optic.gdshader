shader_type spatial;
render_mode unshaded;
varying vec2 lens;
void vertex(){lens=VERTEX.xy/.076;}
void fragment(){
 float r=length(lens);
 vec2 q=lens+VIEW.xy*.54;
 vec3 glass=mix(vec3(.015,.026,.038),vec3(.095,.17,.18),smoothstep(-.4,.6,q.y));
 glass+=vec3(.13,.075,.035)*exp(-abs(q.y+.22*q.x-.1)*8.);
 glass+=vec3(.14,.21,.24)*pow(max(0.,1.-length(q-vec2(-.28,.48))),9.);
 glass+=vec3(.07,.12,.11)*smoothstep(.62,.9,r);
 ALBEDO=glass*(1.-.76*smoothstep(.86,1.,r));
}
