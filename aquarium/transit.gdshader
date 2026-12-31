shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float day;
uniform float rain;
uniform float gold;
uniform float quiet;
#include "res://lane.gdshaderinc"
uniform float sun_x;
#include "res://district.gdshaderinc"
varying vec3 road_pos;
varying float clearance;
uniform bool traffic=false;
varying vec3 norm;
varying flat float tag;
varying vec3 coat;
void vertex(){
 vec3 p=VERTEX;
 vec3 n=NORMAL;
 clearance=p.y;
 tag=COLOR.a;
 coat=COLOR.rgb;
 if(traffic){
  // Phase, signed lane speed, road centre, lane offset. Keep wheel, paint
  // and light vertices on the same rigid frame tangent to the bridge deck.
  vec4 data=INSTANCE_CUSTOM;
  if(tag<.07) coat*=.47+.53*fract(data.x*5.);
  if(abs(UV.x)>.5){
   float cycle=(TIME+7.)/14.;
   float travel=data.z< -600.?18.*(floor(cycle)+smoothstep(0.,5.35,fract(cycle)*14.)):TIME*abs(data.y);
   float a=-travel/.182;
   mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
   p.xy=UV+turn*(p.xy-UV);
   n.xy=turn*n.xy;
  }
  on_road(p,n,data,0.,TIME);
  // The three deck surfaces are at -42.83, -41.512 + lift and -42.83.
  // The detailed tyre is .036 below its axle-frame origin.
  float tread=UV.y!=0.?.036:-.002;
  p.y+=tread-(data.z< -600.?.04:(data.z>0.?.052:.07));
 }
 road_pos=p;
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
 if(tag>.12 && tag<.3){
  vec3 r=reflect(normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz),n);
  float sky=smoothstep(.12,.34,r.y+.08*sin(r.x*12.));
  vec3 glass=mix(vec3(.023,.05,.061),vec3(.25,.38,.49),sky);
  c=mix(c,glass*(.22+.78*day)+rim*.09,.83);
 }
 if(traffic && tag<.39){
  vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
  float f=pow(1.-clamp(abs(dot(n,eye)),0.,1.),4.);
  vec3 beam=normalize(vec3(.23+1.19*sun_x,1.,.62+gold*.72));
  vec3 r=reflect(-eye,n);
  float sun=exposure_at(road_pos)*(1.-.86*rain)*day;
  float cover=textureLod(tree_shade,(road_pos.xz+vec2(160.,233.))/320.,0.).r;
  sun*=1.-cover*.83;
  float occlusion=.28+.72*smoothstep(-.04,.4,clearance);
  vec3 image=city_image(road_pos,r,night);
  float glint=max(0.,dot(beam,r));
  vec3 direct=vec3(1.25,1.11,.92)*sun;
  vec3 soft=vec3(.29,.358,.43)*(.14+day)*(.69+.34*n.y);
  c=coat*(soft+direct*max(0.,dot(n,beam)));
  if(tag<.07)c+=image*(.105+.67*f)+direct*(pow(glint,84.)*.43+pow(glint,720.)*2.5);
  else if(tag<.12)c+=soft*(.013+.053*f);
  else if(tag<.3)c=vec3(.009,.02,.025)*day+image*(.29+.54*f)+direct*pow(glint,480.);
  else c=c*.21+image*.74+direct*pow(glint,90.);
  c*=occlusion;
 }
 if(tag>.39){
  float pulse=tag>.8?.24+1.62*pow(.5+.5*cos(6.7*TIME),8.):1.;
  c=coat*pulse*(.56+night*2.7)*(1.-.31*quiet);
 }
 vec3 haze=mix(vec3(.044,.069,.16),vec3(.64,.78,.91),day);
 ALBEDO=mix(c,haze,clamp(.73*smoothstep(75.,473.,length(VERTEX)*.2)+.23*rain,0.,.88));
}
