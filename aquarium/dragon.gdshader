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
uniform vec4 markings;
uniform float rays;
varying float yaw;
float hash(vec2 v){return fract(sin(dot(v,vec2(121.31,45.73)))*7123.52);}
float flecks(vec2 grid,float density,float regularity,float radius){
 grid.x+=.5*mod(floor(grid.y),2.);
 vec2 id=floor(grid)+markings.z;
 vec2 jitter=vec2(hash(id+31.),hash(id+89.))-.5;
 float d=length(fract(grid)-.5-jitter*(.66-.55*regularity));
 float aa=clamp(length(fwidth(grid))*.29,.035,.38);
 return step(hash(id),density)*(1.-smoothstep(radius-aa,radius+aa,d));
}
float ring(vec2 pos,float size){
 return length(pos*vec2(1.,.91))/size;
}
varying vec3 p;
void vertex(){
 p=VERTEX;
 yaw=MODELVIEW_MATRIX[0].z;
 if(species>=4){
  if(part==3) VERTEX.y*=1.-(.23+.13*fold)*(1.-flare)*UV.y;
  if(part==1||part==2){
   float relax=(1.-flare)*UV.y;
   VERTEX.y*=1.-.26*relax;
   VERTEX.x-=.075*relax;
  }
 }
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
 if(species==4){base=vec3(.14,.29,.48);gem=vec3(.07,.66,1.);trim=vec3(1.,.26,.075);}
 if(species==5){base=vec3(.26,.42,.56);gem=vec3(.16,.56,1.);trim=vec3(.84,.92,1.);}
 if(species==6){base=vec3(.41,.65,.56);gem=vec3(.12,.96,.82);trim=vec3(.98,.68,.23);}
 if(species==7){base=vec3(.28,.46,.56);gem=vec3(.08,.68,.98);trim=vec3(1.,.66,.16);}
 if(species==8){base=vec3(.48,.59,.58);gem=vec3(.24,.65,1.);trim=vec3(.98,.88,.65);}
 vec3 c=base;
 float firelight=0.;
 float sweep=.5+.5*cos(6.1*yaw+4.7*x+9.*y);
 float mask=0.;
 float glint=0.;
 float edge=1.-abs(dot(normalize(NORMAL),VIEW));
 if(part==5){
 if(gape<.04) discard;
 c=mix(vec3(.13,.036,.051),vec3(.61,.21,.14),pow(UV.y,5.));
 c=mix(c,vec3(.91,.75,.43),smoothstep(.92,.99,UV.y));
 }else if(part==0||part==6){
 if(part==6) x+=.389;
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
 if(species>=4){
  vec2 scale_uv=vec2(x*47.,y*57.);
  scale_uv.x+=.5*mod(floor(scale_uv.y),2.);
  float grain=hash(floor(scale_uv)+markings.z);
  float facet=1.-smoothstep(.27,.54,length(fract(scale_uv)-.5));
  float side=1.-smoothstep(.034,.134,abs(y+.012));
  c*=.81+.14*facet+.13*grain;
  glint=(.17+.39*sweep)*(.46+.54*facet)*side;
  if(species==4){
   float orange=1.-smoothstep(.032,.055,length(vec2(x-.435,(y+.009)*1.45)));
   c=mix(c,trim,orange);
   c=mix(c,vec3(.22,.63,.85),smoothstep(.47,.53,x));
   mask=.36*flank*smoothstep(.61,.94,bars);
   glint*=1.-orange;
  }else if(species==5){
   mask=flecks(vec2(x*19.,y*23.),.31,.24,.145)*(1.-smoothstep(.33,.42,x));
   c=mix(c,ink,.21*flank*smoothstep(.3,.99,bars));
   glint+=.13*smoothstep(-.06,.08,y);
  }else if(species==6){
   mask=flecks(vec2(x*36.+.15*sin(63.*y),y*45.+.22*sin(43.*x)+.14*cos(64.*x+41.*y)),.61,.21,.26);
   mask=max(mask,.73*flecks(vec2(x*23.,y*29.),.32,.16,.18));
   c=mix(c,vec3(.62,.64,.35),.32*smoothstep(.01,.1,y));
   gem=mix(vec3(.09,.62,1.),vec3(.16,1.,.69),sweep);
   glint=(.1+.54*sweep)*(.31+.69*facet)*(.52+.48*side);
   firelight=step(royal?.79:.91,grain)*facet*flank*side*
    pow(.5+.5*cos(yaw*10.+x*6.+grain*38.),5.)*(1.-mask);
  }else if(species==7){
   float d=min(ring(vec2(x-.312,y-.013),.045),ring(vec2(x+.545,y),.049));
   for(int j=0;j<3;j++){
    d=min(d,ring(vec2(x+.04+float(j)*.176,y-.009),.063-.004*float(j)));
   }
   d+=.058*sin(192.*x)+.039*sin(237.*y)+.09*bars;
   float rim=(1.-smoothstep(.84,1.12,d))*(.76+.21*cos(61.*x)+.03*grain);
   c=mix(c,trim,rim);
   mask=1.-smoothstep(.56,.81,d);
   glint=(1.-rim)*(.2+.66*exp(-460.*(y-.055)*(y-.055)));
   firelight=(royal?.55:.18)*rim*(1.-mask);
  }else{
   mask=flecks(vec2(x*31.+.21*sin(y*85.),y*38.+.14*sin(15.*x)+.16*cos(x*24.+y*8.)),markings.x,markings.y,.263);
   mask*=side*(1.-.81*smoothstep(.13,.39,x));
   glint+=.13*side;
  }
  if(part==6) c*=.86+.12*sin(UV.x*3.14);
  c=mix(c,ink*.48,mask);
  if(part==0){
   float lip=smoothstep(.395,.445,x)*(1.-gape);
   float line=y+.039-.23*(x-.39)+.005*sin(29.*x);
   c=mix(c,base*.68,lip*(1.-smoothstep(.006,.022,abs(line))));
   c=mix(c,ink*.35,lip*(1.-smoothstep(.002,.006,abs(line))));
   glint*=1.-lip;
  }
  glint*=1.-mask;
 }else if(species==0){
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
 glint+=scallop*(species>=4?.045:.11)*(1.-mask);
 }else if(species>=4){
  float v=UV.y;
  float count=part==1?rays:(part==2?rays*.61:16.);
  float ray=UV.x*count;
  float rib=pow(.5+.5*cos(ray*6.283),2.);
  float tip=v+.009*cos(ray*6.283);
  float band=smoothstep(.06,.54,v)*(1.-smoothstep(.79,.94,v));
  c=mix(ink,base,.14+.44*band);
  glint=(.09+.74*band)*(.21+.79*rib);
  if(species==6)gem=mix(vec3(.12,.55,.9),gem,sweep);
  if(species==4&&part!=2){
   c=mix(c,trim,smoothstep(.74,.81,tip));
   glint*=1.-smoothstep(.68,.76,v);
  }else if(species==5&&part==3){
   c=mix(ink,vec3(.53,.42,.34),.55*band);
   glint*=.48;
  }else if(species==6){
   c=mix(c,trim,.55*rib*v);
   glint*=1.-.79*flecks(vec2(ray,v*7.),.49,.6,.2);
  }else if(species==7){glint*=.62;}
  if(part==4){
   if(species==6){
    c=mix(vec3(.61,.22,.07),vec3(1.,.64,.15),rib);
    c*=1.-.83*flecks(vec2(ray,v*7.),.62,.7,.21);
   }else{
    c=mix(base,vec3(1.,.32,.12),species==4?1.-smoothstep(.19,.66,v):.12);
    if(species==5) c*=.65+.35*sin(23.*v);
   }
   glint*=.19;
  }else{
   float rim=smoothstep(.924,.979,tip);
   if(species==7)rim*=.18;
   c=mix(c,trim,rim);
   glint*=1.-rim;
   if(part==1&&markings.w>0.){
    float patch=(1.-smoothstep(.042,.092,abs(UV.x-markings.w+.022*sin(9.*v))))*band;
    c=mix(c,trim,patch*.96);
    glint*=1.-.88*patch;
    firelight=.19*patch;
   }
   if(royal){
    float seam=1.-smoothstep(.008,.032,abs(tip-.86-.032*sin(28.*UV.x+float(species))));
    c=mix(c,trim,seam);
    firelight+=.37*seam;
    glint+=.19*rib;
   }
  }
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
 if(species>=4){
  flash=(.45+.55*sweep)*(.76+.24*flare);
  sheen=mix(gem,vec3(.2,.52,1.),.36*edge);
  c*=.91+.09*flare;
 }else if(royal) sheen=mix(sheen,vec3(1.,.79,.29),.35+.35*sin(x*24.));
 c=mix(c,sheen,clamp(glint*flash,0.,1.));
 c=mix(c,vec3(1.,.42,.035),firelight);
 ALBEDO=pow(max(vec3(0.),c),vec3(2.1));
 ROUGHNESS=species>=4?.54:.4;
 METALLIC=.19;
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 vec3 reflected=pearl_flash(vec2(x*2.56,y*2.48),n,VIEW,VERTEX,VIEW_MATRIX,gem,sheen,glint,part==0?.36:.14);
 EMISSION=vec3(1.,.42,.045)*firelight*radiance+ALBEDO*.1+reflected*(.43+.15*flare)+sheen*glint*flash*clamp(radiance,0.,1.6)*.18;
}
