shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform int part;
uniform int morph;
uniform float body_depth;
uniform vec4 pigment:source_color;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
uniform float radiance=.85;
uniform vec4 key_light=vec4(1.,5.,2.,1.);
uniform vec3 key_rgb=vec3(1.);
uniform bool distant_key=false;
varying vec3 skin;
varying flat vec3 up;
varying flat vec3 along;
float hash(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.11369,.13787));h+=dot(h,h.yzx+19.19);return fract((h.x+h.y)*h.z);}
float noise(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
	separation=1.;
	if(part<=4) separation=fish_relief(VERTEX,NORMAL,part==0,UV,.232+.125*NORMAL.y*NORMAL.y,phase,(part==1?18.:24.));
 up=normalize(MODELVIEW_MATRIX[1].xyz);
 along=normalize(MODELVIEW_MATRIX[0].xyz);
 skin=VERTEX;
 if(part==1) skin.x-=.565;
 if(part==4) skin.xy+=morph>=6?vec2(.214,-.079):vec2(.192,-.07);
 float r=max(0.,.25-skin.x);
 float wave=.099*power*sin(phase*.79-r*3.85)-.19*steering;
 if(part!=4){
  VERTEX.z+=r*r*wave;
  if(part==2||part==3){
   float free_end=UV.x*UV.x;
   VERTEX.z+=free_end*(.043*sin(phase*.52+skin.x*8.)-.08*steering);
   if(morph<6){
    float drag=free_end*(.098*fold+.017*sin(phase*.52-UV.x*3.+skin.y));
    VERTEX.y-=skin.y*drag;
    VERTEX.x-=abs(skin.y)*drag*.63;
   }
  }
  if(part>=5){
   float u=UV.x;
   float trail=phase*.36-4.*u+(part==5?.47:0.);
   VERTEX.z+=u*u*(.057*sin(trail)-.064*steering);
   VERTEX.y+=u*u*(.026*cos(trail)-.019*fold);
   VERTEX.x-=u*u*.027*fold;
  }
 }
}
float band(float d,float w){return 1.-smoothstep(w-.006,w+.006,abs(d));}
// Distorted cells. The second nearest centre gives a connected network,
// the first gives open rosettes. Both stay fixed on the moving skin.
vec2 spots(vec2 p){
 vec2 base=floor(p), f=fract(p);
 vec2 best=vec2(4.);
 for(int i=-1;i<=1;i++){
  for(int j=-1;j<=1;j++){
   vec2 a=vec2(float(i),float(j));
   vec2 offset=a+.16+.68*vec2(hash(base+a),hash(base+a+26.7))-f;
   float d=dot(offset,offset);
   best=vec2(min(d,best.x),min(best.y,max(d,best.x)));
  }
 }
 return sqrt(best);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(part!=0&&!FRONT_FACING) n=-n;
 float x=skin.x,y=skin.y/body_depth;
 vec2 uv=skin.xy;
 float grain=noise(uv*57.);
 bool disc=morph>=6;
 float plate=part==0?1.-smoothstep(.213,.33,x):0.;
 // Arc the rows up over the shoulder, thin them toward the tail.
 vec2 q=vec2(x,skin.y*(1.+.13*x*x)-.085*x*x+.009*sin(7.*x+4.*y))*(disc?vec2(44.,48.):vec2(35.,43.));
 float detail=1.-smoothstep(.35,1.28,length(fwidth(q)));
 float soft=clamp(fwidth(q.x)*.48,.012,.16);
 q.x+=.5*mod(floor(q.y),2.);
 float seed=hash(floor(q));
 vec2 cell=fract(q)-.5;
 float arc=fract(q.x-.94*cell.y*cell.y+.286)-.5;
 float seam=(1.-smoothstep(.021,.076+soft,abs(arc)))*detail*plate;
 float ridge=(1.-smoothstep(.016,.098+soft,abs(arc+.102)))*detail*plate;
 float rays=part>=5?5.:part==4?11.:part==1?17.:disc?32.:24.;
 float ray_phase=UV.y*rays+.061*sin(UV.x*3.);
 if(part==4) ray_phase+=.17*sin(UV.x*4.);
 float resolved=1.-smoothstep(.28,.9,fwidth(ray_phase));
 float ray=mix(.24,pow(.5+.5*cos(ray_phase*6.283185),5.),resolved);
 if(part==1 || part==4) ray=mix(ray,ray*.66+.34*pow(.5+.5*cos(12.566*ray_phase),4.),resolved*smoothstep(.38,.84,UV.x));
 float edge_light=smoothstep(.93,1.,UV.x);
 vec3 color=pigment.rgb;
 float ink=0.,foil=.64;
 if(morph<6){
  float bar=x+.046*y-.028*y*y+.009*grain+.012*(noise(uv*13.)-.5);
  float taper=1.-.38*smoothstep(.42,.98,abs(y));
  ink=max(max(band(bar-.378,.044),band(bar-.094,.047*taper)),max(band(bar+.215,.06*taper),band(bar+.467,.026)));
  if(morph==1){ink=0.;color=mix(vec3(.77,.68,.58),vec3(.97,.314,.014),smoothstep(.29,.78,y+.96*x+.15*grain));}
  if(morph==2){ink=.41+.51*ink;foil=.34;}
  if(morph==3)ink=smoothstep(.42,.56,.49*noise(uv*9.)+.33*noise(uv*21.)+.18*grain+.19*ink);
  if(morph==4){
   ink*=.21;
   color=mix(vec3(.016,.097,.34),color,.94-.33*abs(y));
   color+=vec3(.002,.102,.17)*smoothstep(.45,.83,grain);
  }
  if(morph==5)ink=max(ink,.29*band(bar+.053,.023));
  if(part==2||part==3){
   float sail=band(UV.y-(part==2?.52:.425),.087);
   if(morph==0||morph==5)ink=mix(ink,sail,smoothstep(.03,.52,UV.x));
   if(morph==4)ink*=.24;
   color=mix(color,vec3(.068,.25,.39),.29*UV.x);
  }
  if(part==1){
   ink*=.35;
   float ladder=pow(.5+.5*cos(51.*UV.x+UV.y*3.+1.7*noise(uv*25.)),4.);
   ink+=.36*ladder*ray;
  }
  if(part==0){
   float crown=smoothstep(.14,.49,x+.32*y);
   color+=vec3(.037,.151,.19)*crown*pow(grain,2.);
   foil+=.39*crown;
  }
  color=mix(color,vec3(.012,.009,.018),ink*.978);
 }else{
  vec2 P=uv+vec2(.012,-.012);
  float outer=length(P*vec2(1.03,1.));
  float fin=smoothstep(.384,.533,outer);
  float cheek=smoothstep(.22,.374,x);
  float warp=noise(uv*vec2(7.,12.))-.5;
  float wisp=noise(uv*vec2(14.,29.))-.5;
  vec2 p=P+vec2(.034*(noise(uv*18.)-.5),.031*warp+.011*wisp+.034*x*x);
  vec2 orbital=uv-vec2(.408,.032);
  float face=sin(143.*(p.y+.028*sin(24.*p.x+11.*p.y)-.55*orbital.x*sign(p.y)*smoothstep(.02,.21,abs(p.y)))+3.*warp+1.5*wisp);
  face=mix(face,sin(150.*length(orbital)+1.8*wisp),1.-smoothstep(.058,.116,length(orbital)));
  float tide=p.y*137.+4.1*warp+1.06*sin(18.*x+8.*y)+1.36*sin(y*13.+x*7.)+1.5*wisp;
  float roll=smoothstep(.21,.47,abs(uv.y));
  float contour=length(vec2(.69*(x+.028),uv.y+.009));
  float ribbon=sin(mix(tide,sign(uv.y)*contour*137.+1.2*wisp+3.5*warp,roll));
  float flow=smoothstep(-.14,.31,mix(ribbon,face,cheek));
  vec3 turquoise=mix(vec3(.004,.57,.52),vec3(.036,.24,.89),fin*.78+abs(y)*.16);
  vec3 honey=mix(vec3(.82,.31,.029),vec3(.99,.55,.055),cheek);
  if(morph==6){
   // S. discus: the first, fifth and ninth bars dominate.
   float axis=(x+.012*sin(y*4.)+.008*warp+.049)*8.77;
   float bars=(1.-smoothstep(.035,.18,abs(fract(axis+.5)-.5)))*step(abs(axis),4.4);
   float mid=1.-smoothstep(.28,.42,abs(axis+.058*warp));
   ink=max(.32*bars,max(1.-smoothstep(.115,.248,abs(axis-4.+y*.41)),max(mid,1.-smoothstep(.13,.235,abs(axis+4.)))));
   color=mix(vec3(.265,.057,.026),honey,smoothstep(-.19,.49,x));
   color=mix(color,turquoise,flow*(.54+.43*max(fin,cheek)));
   color=mix(color,vec3(.008,.005,.012),ink*.988);
   foil=.12+.59*flow;
  }
  if(morph==7){
   float striae=sin(tide*.83+2.6*wisp+2.3*noise(uv*vec2(9.,25.)))+.53*sin(62.*p.x+39.*p.y+4.*warp);
   vec2 maze=spots(p*vec2(9.,14.)+.31*vec2(warp,wisp));
   float island=.235-(maze.y-maze.x);
   striae=mix(striae,-island*4.,.31+.27*warp);
   striae=mix(striae,ribbon,roll);
   float blue=smoothstep(-.21,.14,mix(striae,face,cheek));
   color=mix(vec3(.48,.012,.005),turquoise,blue);
   foil=.075+.72*blue;
  }
  if(morph==8){
   color=mix(vec3(.008,.115,.59),pigment.rgb,.92-.46*fin+.035*flow-.24*abs(y));
   foil=.6+.17*flow;
  }
  if(morph==9||morph==11){
   vec2 uv_lace=p*vec2(19.,20.)+.31*vec2(wisp,warp)+.051*grain;
   uv_lace+=vec2(.31*sin(x*39.+y*4.),.22*sin(y*21.+x*26.));
   vec2 d=spots(uv_lace);
   float lace=1.-smoothstep(.084,.193,d.y-d.x+.18*wisp+.202*warp);
   lace=mix(lace,1.-smoothstep(.24,.386,d.x),smoothstep(.21,.69,warp+.48*grain));
   float size=.265+.09*warp+.059*wisp;
   float ring=1.-smoothstep(.06,.115,abs(d.x-size+.075*wisp));
   float dot_mask=1.-smoothstep(size-.067,size+.012,d.x);
   float mask=morph==11?mix(ring,dot_mask,smoothstep(-.28,.19,warp+.51*wisp)):lace;
   mask=mix(mask,flow,smoothstep(.23,.51,max(abs(uv.y),x)+.07*warp));
   vec3 cream=mix(vec3(.87,.77,.52),vec3(.16,.63,.73),max(fin,.67*smoothstep(-.25,.53,y)));
   vec3 red=mix(vec3(.65,.012,.006),honey,cheek*.52);
   color=morph==11?mix(cream,red,mask):mix(red,cream,mask);
   foil=.058+.39*(morph==11?1.-mask:mask);
  }
  if(morph==10){
   color=mix(vec3(.66,.009,.002),vec3(.95,.117,.006),.54+warp*.35-.43*abs(y));
   color=mix(color,vec3(.97,.69,.42),smoothstep(.265,.476,x+.023*grain));
   foil=.076+.103*fin;
  }
  if(part==2||part==3){
   float edge=band(UV.x-.788,.086)*smoothstep(.0,.28,UV.y);
   if(morph==6||morph==7||morph==8) color*=1.-.83*edge;
   color+=vec3(.088,.048,.019)*edge_light;
  }
  if(part==1||part==4){
   ink=0.;foil=.1;
   color=mix(vec3(.23,.174,.097),vec3(.73,.49,.19),ray);
   if(morph==8) color=vec3(.084,.39,.64);
  }
 }
 if(part==0){
  color*=clamp(1.02+.16*y-.46*y*y+.10*(grain-.5),.47,1.1)*(1.-.29*seam+.15*ridge+.07*(seed-.5)*detail*plate);
  float lower=smoothstep(.018,.251,-skin.y);
  float gill_x=disc?.232+.051*y+.19*y*y+.053*lower:.231+.125*y*y;
  float slit=x-gill_x;
  float lobe=(1.-smoothstep(.34,.52,abs(y+.129)));
  float gill=band(slit,.005)*lobe;
  color*=1.-gill*.84-.23*exp(-abs(slit)*51.)*lobe;
  color+=vec3(.081,.103,.086)*band(slit-.011,.004)*lobe;
  if(disc){
   float rim=length((uv-vec2(.408,.032))*vec2(.98,1.));
   float nostril=length((uv-vec2(.489,.007))*vec2(.72,1.));
   color*=.61+.39*smoothstep(.042,.059,rim);
   color*=.26+.74*smoothstep(.003,.008,nostril);
   color*=1.-.67*band(skin.y+.043-.19*(.55-x),.003)*smoothstep(.489,.531,x);
  }
  n=normalize(n+(along*(.052*sin(arc*6.283)+.059*ridge)+up*.061*sin(cell.y*6.283))*plate*detail);
  NORMAL=n;
 }else{
  color*=mix(.48,.84,float(morph>=6))+.39*ray+.09*edge_light;
  foil*=.36+.42*ray;
  if(morph==2) color+=vec3(.046,.078,.103)*edge_light;
  if(part>=5){
   ink=0.; foil=.14+.22*ray;
   float spine=1.-smoothstep(.08,.24,UV.y);
   vec3 tint=morph==2?vec3(.054,.082,.097):morph==8?vec3(.15,.54,.89):disc?vec3(.84,.215,.029):vec3(.41,.78,.93);
   if(morph==6||morph==10) tint*=vec3(.68,.42,.32);
   color=tint*(.64+.53*ray+.32*spine)+vec3(.22,.17,.11)*spine;
  }
 }
 vec3 l=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
 float flux=radiance*key_light.w/(1.+(distant_key?0.:.023*dot(l,l)));
 l*=inversesqrt(max(dot(l,l),.00001));
 vec3 h=VIEW+l;
 h*=inversesqrt(max(dot(h,h),.00001));
 float facing=clamp(dot(n,VIEW),0.,1.);
 float lit=dot(n,l);
 // Project the half vector along the actual flank. Reflectors face slightly
 // upwards beneath the skin, giving a band even under an overhead lamp.
 vec3 plane=normalize(n+up*(.37+.118*y+.075*grain));
 float alignment=clamp(dot(h,plane),0.,1.);
 float turn=dot(h,along);
 float hue=smoothstep(.025,.53,.69*(1.-facing)+.31*(1.-alignment)+.14*turn+.088*detail*(seed-.5)+.065*y);
 vec3 film=mix(vec3(.026,.92,.63),vec3(.036,.54,1.),smoothstep(.0,.51,hue));
 film=mix(film,vec3(.43,.215,1.),smoothstep(.53,.99,hue));
 if(morph==10) film=mix(vec3(.97,.45,.102),vec3(.98,.37,.41),hue);
 if(morph==9) film=mix(vec3(.97,.79,.48),vec3(.18,.85,1.),hue);
 if(morph==8) film=mix(vec3(.012,.87,1.),vec3(.28,.24,1.),hue);
 float shimmer=.43+(.27*(seed-.5)+.22*(.38-length(vec2(arc,cell.y))))*detail+.43*ridge;
 float gate=smoothstep(-.18,.35,lit+.16)*smoothstep(.015,.32,facing);
 float track=abs(dot(along,h)-.42*x+.17*y+.028*sin(18.*skin.y+9.*x));
 float sweep=exp(-track*track*145.)*smoothstep(-.85,.37,y);
 float tilt=gate*(.067+.32*pow(alignment,9.)+1.01*pow(alignment,52.)+1.12*sweep);
 float border=1.-smoothstep(.01,.38,abs(dot(n,VIEW)));
 ALBEDO=color*.68*(.71+.25*max(0.,n.z)+.17*max(0.,n.y)+.17*grain-.31*border);
 if(part==0) ALBEDO+=vec3(.061,.13,.14)*shimmer*foil*detail*(1.-ink);
 float glint=pow(alignment,93.)*(ridge+.29*plate*detail*smoothstep(.68,.96,seed));
 vec3 sheen=mix(film,vec3(.21,.99,.68),.33*sweep)*tilt*shimmer+mix(film,vec3(1.),.59)*gate*glint*.56;
 EMISSION=.061*color+key_rgb*flux*sheen*foil*(1.-ink*.97);
 ROUGHNESS=.46+.21*ink-.1*ridge; SPECULAR=.26;
 ALPHA=part==0?1.:part>=5?mix(.52+.43*ray,.99,max(smoothstep(.25,.51,UV.x),1.-smoothstep(.06,.22,UV.y))):(part==4?.29+.39*ray:mix(morph>=6 && part!=1?.995:.82,(morph>=6 && part!=1?.74:.39)+.23*ray,UV.x));
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	if(part<=4) wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,part==0,UV,vec2(34.,43.),(part==1?18.:24.));
	if(part!=0 && part<=4) ALPHA*=1.-.19*smoothstep(.12,1.,UV.x);
}
