shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float day;
uniform float rain;
uniform float gold;
uniform float quiet;
#include "res://lane.gdshaderinc"
uniform bool traffic=false;
varying vec3 norm;
varying flat float tag;
varying vec3 coat;
void vertex(){
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 tag=COLOR.a;
 coat=COLOR.rgb;
 if(traffic){
  // Phase, signed lane speed, road centre, lane offset. Keep wheel, paint
  // and light vertices on the same rigid frame tangent to the bridge deck.
  vec4 data=INSTANCE_CUSTOM;
  if(tag<.07) coat*=.47+.53*fract(data.x*5.);
  on_road(p,n,data,0.,TIME);
 }
 norm=MODEL_NORMAL_MATRIX*n;
 VERTEX=p;
}
void fragment(){
 vec3 n=normalize(norm);
 float night=1.-smoothstep(.07,.84,day-.35*gold);
 float key=max(0.,dot(n,normalize(vec3(-.45,.81,.37))));
 float rim=1.-abs(dot(normalize(NORMAL),VIEW));
 vec3 c=coat*(vec3(.084,.115,.201)+day*(.32+.73*key)+vec3(.61,.24,.072)*gold*key);
 c+=vec3(.32,.56,.77)*pow(rim,3.)*(.086+.22*day);
 if(tag>.12 && tag<.3) c+=vec3(.082,.21,.36)*(.16+.64*day)*(.5+.5*n.y);
 if(tag>.39){
  float pulse=tag>.8?.24+1.62*pow(.5+.5*cos(6.7*TIME),8.):1.;
  c=coat*pulse*(.56+night*2.7)*(1.-.31*quiet);
 }
 vec3 haze=mix(vec3(.044,.069,.16),vec3(.64,.78,.91),day);
 ALBEDO=mix(c,haze,clamp(.73*smoothstep(75.,473.,length(VERTEX)*.2)+.23*rain,0.,.88));
}
