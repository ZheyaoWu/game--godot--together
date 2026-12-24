shader_type spatial;
render_mode cull_disabled;
uniform int species;
uniform int part;
uniform bool royal;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
#include "res://pearl.gdshaderinc"
uniform float flare;
uniform float gape;
varying vec3 p;
float hash(vec2 v){return fract(sin(dot(v,vec2(121.31,45.73)))*7123.52);}
void vertex(){
 p=VERTEX;
 if(part==5){
 VERTEX.y=-.016+VERTEX.y*(.004+.064*gape);
 VERTEX.z*=.45+.55*gape;
 }
 if(part==0){
 float lip=smoothstep(.346,.488,p.x);
 VERTEX.y=mix(p.y,.061+p.y*.36,lip*gape);
 VERTEX.x-=.033*lip*gape;
 }
 if(part<4){
 float flex=smoothstep(.13,1.15,-p.x);
 VERTEX.z+=flex*(.155*power*sin(phase*.78+p.x*5.)+.18*steering);
 if(part==1||part==2) VERTEX.y*=1.+UV.y*(flare*.22-.13*fold);
 }
}
void fragment(){
 float x=p.x,y=p.y;

 vec3 base=vec3(.12,.32,.38), ink=vec3(.016,.051,.09), gem=vec3(.12,.93,1.),trim=vec3(1.,.39,.09);
 if(species==1){base=vec3(.34,.2,.17);ink=vec3(.072,.033,.046);gem=vec3(.73,.98,1.);trim=vec3(.79,.33,.19);}
 if(species==2){base=vec3(.22,.18,.13);ink=vec3(.065,.046,.032);gem=vec3(1.,.84,.32);trim=vec3(1.,.56,.08);}
 if(species==3){base=vec3(.52,.48,.32);ink=vec3(.105,.1,.067);gem=vec3(.7,.75,.44);trim=vec3(.75,.62,.37);}
 vec3 c=base;
 float glint=0.;
 float edge=1.-abs(dot(normalize(NORMAL),VIEW));
 if(part==5){
 if(gape<.04) discard;
 c=mix(vec3(.13,.036,.051),vec3(.61,.21,.14),pow(UV.y,5.));
 c=mix(c,vec3(.91,.75,.43),smoothstep(.92,.99,UV.y));
 }else if(part==0){
 vec2 s=vec2(x*64.,y*84.);
 s.x+=mod(floor(s.y),2.)*.5;
 float seed=hash(floor(s));
 float scale_glow=1.-smoothstep(.17,.54,length(fract(s)-.5));
 float scallop=smoothstep(.32,.53,length(fract(s)-vec2(.65,.5)));
 float n=.08*sin(83.*x+sin(y*75.))+.065*cos(y*111.-x*48.);
 float bars=sin(51.*x+abs(y)*21.+sin(x*31.)*.63)+n;
 float flank=1.-smoothstep(.16,.37,x);
 c=mix(base,ink,.52*smoothstep(.02,.16,y));
 c=mix(c,mix(base,vec3(.95,.85,.67),.66),smoothstep(.03,.128,-y));
 if(species==0){
 c=mix(c,trim,flank*smoothstep(.25,.62,bars)*smoothstep(-.032,.03,y+n*.29));
 glint=(.26+.64*scale_glow*smoothstep(.45,.93,seed))*smoothstep(-.1,-.02,y);
 }else if(species==1){
 c=mix(c,ink,.83*flank*smoothstep(-.15,.37,bars));
 float eye=length(vec2(x+.526,y-.01));
 c=mix(c,trim,1.-smoothstep(.04,.044,eye));
 c=mix(c,ink*.24,1.-smoothstep(.033,.038,eye));
 glint=step(.883,seed)*(1.-smoothstep(.18,.32,length(fract(s)-.5)))*smoothstep(.05,.07,eye);
 }else if(species==2){
 float fire=flank*smoothstep(-.08,.4,bars+.42*sin(y*47.+x*12.)+seed*.38);
 c=mix(c,trim,fire*smoothstep(-.15,-.035,y));
 c=mix(c,ink,step(.73,seed)*scale_glow*.87);
 glint=fire*.36;
 }else{
 float blot=sin(x*33.+sin(y*46.)*.83)+cos(y*76.+sin(x*41.))+n+seed*.52;
 c=mix(c,ink,smoothstep(.56,.91,blot)*flank);
 if(royal){
 float gold=(1.-smoothstep(.05,.19,abs(blot-.73)))*flank;
 c=mix(c,vec3(1.,.74,.2),gold);
 glint+=.84*gold;
 }
 c=mix(c,ink,smoothstep(.28,.35,x)*(1.-smoothstep(.009,.022,abs(y-.17*(x-.26)))));
 glint+=.14*seed;
 }
 c*=.98+.08*seed-.16*scallop;
 glint+=scallop*.11;
 }else{
 float v=UV.y;
 float rib=pow(.5+.5*cos(UV.x*6.283*(part==1?42.:part==2?28.:17.)),3.);
 c=mix(ink,base,.36+.45*sin(v*3.14));
 glint=(.18+.71*rib)*smoothstep(.0,.5,v);
 if(species==1 && part==2) { gem=vec3(.11,.78,1.);glint+=.4; }
 if(species==3) glint*=.27;
 if(species==1) glint*=.36+.64*step(.86,hash(floor(UV*vec2(43.,7.))));
 if((part==4 && species!=3) || (part==3 && species==0)){
 c=mix(c,trim,smoothstep(.0,.24,sin(v*16.+.5*sin(UV.x*7.))));
 glint*=.48;
 }
 c=mix(c,trim,smoothstep(.88,.97,v));
 if(royal) glint+=smoothstep(.945,.99,v);
 }
 float flash=.4+.6*pow(.5+.5*cos(9.*edge+6.*x+2.*VIEW.x),2.);
 vec3 sheen=mix(gem,vec3(.36,.58,1.),edge*.35);
 if(royal) sheen=mix(sheen,vec3(1.,.79,.29),.35+.35*sin(x*24.));
 c=mix(c,sheen,clamp(glint*flash,0.,1.));
 ALBEDO=pow(c,vec3(2.1));
 ROUGHNESS=.4;
 METALLIC=.19;
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 vec3 reflected=pearl_flash(vec2(x*2.56,y*2.48),n,VIEW,VERTEX,VIEW_MATRIX,gem,sheen,glint,part==0?.36:.14);
 EMISSION=ALBEDO*.1+reflected*(.43+.15*flare)+sheen*glint*flash*clamp(radiance,0.,1.6)*.18;
}
