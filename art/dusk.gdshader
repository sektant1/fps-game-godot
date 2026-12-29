shader_type sky;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
 vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(0.,d.y);
 vec3 c=mix(vec3(.34,.48,.59),vec3(.075,.14,.23),smoothstep(.0,.45,h));
 c=mix(c,vec3(.025,.028,.13),smoothstep(.24,.87,h));
 vec2 p=vec2(TIME*.012,0.)+d.xz/max(.03,h)*vec2(1.,4.);
 float n=noise(p)*.58+noise(p*2.6)*.29+noise(p*6.)*.13;
 c+=vec3(.045,.08,.11)*smoothstep(.56,.63,n)*smoothstep(.05,.32,h);
 vec3 axis=normalize(vec3(-.29,.48,-1.));
 vec2 q=vec2(dot(d,normalize(cross(axis,vec3(0,1,0)))),dot(d,normalize(cross(normalize(cross(axis,vec3(0,1,0))),axis))));
 float r=length(q);
 if(dot(axis,d)>0.){
  vec2 v=mat2(vec2(.94,-.342),vec2(.342,.94))*q;
  float ring=length(v*vec2(1.,6.));
  c+=vec3(.48,.18,.065)*exp(-abs(r-.211)*14.);
  if(r<.211){
   float z=sqrt(.211*.211-r*r);
   float light=smoothstep(-.18,.19,dot(vec3(q,z),vec3(.72,.4,.23)));
   c=mix(vec3(.075,.10,.18),vec3(.95,.43,.18),light)+noise(v*vec2(4,100))*.055;
  }
  if((v.y<0.||r>.211)&&ring>.27&&ring<.52){
   c=mix(c,vec3(.51,.29,.19),.23+.42*step(.42,ring)+.24*sin(ring*370.));
  }
 }
 c+=step(.998,hash(floor(d.xy*420.)))*smoothstep(.31,.72,h)*.8;
 COLOR=c;
}
