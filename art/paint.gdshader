shader_type spatial;
uniform vec3 enamel : source_color;
uniform bool walnut = false;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 float edge=pow(1.-abs(dot(VIEW,NORMAL)),3.);
 vec3 cell=floor(point*370.);
 float speck=fract(52.982*fract(dot(cell,vec3(.06711,.00584,.02917))))-.5;
 float fade=1.-smoothstep(.001,.006,length(fwidth(point)));
 float grain=sin(point.y*162.+sin(point.z*15.+point.y*32.)*1.8+point.x*70.);
 float pores=sin(point.y*568.+grain*4.+sin(point.z*34.)*1.3);
 float wood=.91+.105*grain+.064*pores*fade;
 ALBEDO=enamel*((walnut?wood:1.)+.075*speck*fade);
 METALLIC=walnut?.02:.61;
 ROUGHNESS=(walnut?.54:.39)+speck*.11*fade;
 EMISSION=enamel*(walnut?.105:.078)+vec3(.069,.084,.092)*edge;
}
