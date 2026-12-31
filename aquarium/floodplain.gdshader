shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform int species;
uniform bool male;
uniform int section;
uniform vec4 base:source_color;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
uniform float radiance=1.;
uniform vec4 key_light;
uniform vec3 key_rgb;
uniform bool distant_key;
uniform int stream_tint;
varying vec3 p;
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
	separation=fish_relief(VERTEX,NORMAL,section==0,UV,.232+.095*UV.x*UV.x,phase,(section==1?18.:12.));
 p=VERTEX;
 float r=max(0.,.22-p.x+(section==1?.59:0.));
 if(section==4) r=0.;
 float amp=power*(species==40?.096:species==41?.152:.122);
 float stroke=phase*(species==41||species==43?1.44:1.12)-r*3.7;
 float bend=amp*sin(stroke)-.18*steering;
 VERTEX.z+=r*r*bend;
 NORMAL=normalize(vec3(NORMAL.x+NORMAL.z*r*(2.*bend-3.7*r*amp*cos(stroke)),NORMAL.yz));
 if(section==1) VERTEX.y*=1.-.14*UV.x*fold;
 if(section==4) VERTEX.z+=.012*UV.x*UV.x*sin(phase-UV.y*3.);
}
void fragment(){
 float y=UV.x;
 float silver=1.-smoothstep(-.65,1.,y);
 vec3 c=mix(base.rgb*.26,vec3(.84,.85,.73),silver);
 if(species==41) c=mix(vec3(.046,.12,.14),vec3(.74,.84,.89),1.-smoothstep(.14,.8,y));
 vec2 q=p.xy*vec2(25.,34.);
 q.x+=floor(q.y)*.5;
 vec2 a=fract(q)-.5;
 float detail=1.-smoothstep(.31,1.1,length(fwidth(p.xy)*vec2(25.,34.)));
 float arc=a.x+.37-1.21*a.y*a.y;
 float edge=(1.-smoothstep(.013,.112,abs(arc)))*detail;
 float lip=(1.-smoothstep(.03,.19,abs(arc-.105)))*detail;
 float facet=fract(sin(dot(floor(q),vec2(18.31,7.73)))*3621.7);
 float below=1.-smoothstep(-.47,.21,y);
 float scales=smoothstep(-.59,-.4,p.x)*(1.-smoothstep(.16,.31,p.x));
 c=mix(c,vec3(.74,.79,.69),.25*below);
 float line=1.-smoothstep(.006,.013,abs(p.y+.036*cos(p.x*4.)));
 vec3 fin=base.rgb;
 float band=1.-smoothstep(.015,.034,abs(p.y-.004+.014*sin(5.*p.x)));
 if(species==42){
  c=mix(vec3(.076,.12,.086),vec3(.72,.75,.57),silver);
  c=mix(c,vec3(.016,.28,.48),band*(1.-smoothstep(-.19,.043,p.x)));
  if(male) c=mix(c,vec3(.92,.19,.041),smoothstep(.25,.87,-y)*smoothstep(-.3,.18,p.x));
  fin=male&&section==3?vec3(.89,.088,.022):vec3(.74,.43,.09);
 }else if(species==43){
  c=mix(c,vec3(.043,.036,.02),band*.68);
  c*=1.-.34*edge;
 }else if(species==44){
  c=mix(vec3(.45,.179,.058),vec3(.86,.63,.33),silver);
  c=mix(c,vec3(.013,.009,.019),(1.-smoothstep(.018,.045,abs(p.y+.021)))*(1.-smoothstep(.17,.283,p.x)));
  c+=vec3(.44,.36,.068)*(1.-smoothstep(.003,.019,abs(p.y-.028)));
  if(section==1) fin=vec3(.89,.045,.008);
 }else if(species==45){
  float bars=1.-smoothstep(.146,.28,abs(fract((p.x+.038*y+.021*sin(y*5.))*6.+.43)-.5));
  c=mix(c,vec3(.052,.046,.032),bars*(1.-smoothstep(.21,.32,p.x))*smoothstep(-.83,-.28,y)*(male?.51:.94));
  fin=vec3(.81,.235,.052);
 }
 float operculum=abs(p.x-.232-.095*y*y);
 c*=1.-.45*(1.-smoothstep(.003,.013,operculum))*(1.-smoothstep(.37,.75,abs(y)));
 float ribs=UV.y*(section==1?18.:section==3?12.:10.)+.03*sin(6.28*UV.x);
 float ray=1.-smoothstep(.015,.139,abs(abs(fract(ribs+.5)-.5)-.23*smoothstep(.38,.91,UV.x)));
 c*=1.+scales*(.11*(facet-.5)*detail+.18*lip);
 if(species==40) fin=mix(fin,vec3(.14,.112,.072),.58);
 if(species==44 && section!=1) fin=mix(fin,vec3(.81,.59,.47),.48);
 ALBEDO=section==0?c*(1.-.26*edge*scales-.18*line):fin*(.44+.5*ray);
 ALPHA=section==0?1.:(section==4?.16:section==1?.52:.36)+.28*ray;
 ROUGHNESS=.4;
 vec3 l=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
 vec3 H=normalize(VIEW+normalize(l+vec3(.00001)));
 float gleam=pow(max(0.,dot(NORMAL,H)),18.)*(.12+.54*edge);
 float shimmer=1.-smoothstep(.02,.116,abs(abs(dot(NORMAL,VIEW))-.78-.28*(facet-.5)));
 gleam+=section==0?scales*lip*shimmer*.57:0.;
 if(section==0 && species==42) gleam+=.4*band*(1.-smoothstep(-.19,.043,p.x));
 if(section==0 && species==44) gleam+=.26*(1.-smoothstep(.003,.019,abs(p.y-.028)));
 vec3 foil=mix(vec3(.096,.65,.78),vec3(.93,.77,.32),smoothstep(-.54,.38,y));
 EMISSION=ALBEDO*.14+foil*key_rgb*radiance*key_light.w*gleam*(section==0?1.:.34);
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,section==0,UV,vec2(27.,33.),(section==1?18.:12.));
	if(section!=0) ALPHA*=1.-.19*smoothstep(.12,1.,UV.x);
}
