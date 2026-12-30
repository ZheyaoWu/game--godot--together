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
float hash(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.11369,.13787));h+=dot(h,h.yzx+19.19);return fract((h.x+h.y)*h.z);}
float noise(vec2 p){
 vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
 skin=VERTEX;
 if(part==1) skin.x-=.565;
 if(part==4) skin.xy+=vec2(.192,-.07);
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
  if(part>=5){VERTEX.z+=UV.x*UV.x*.1*sin(phase*.41-4.*UV.x);VERTEX.y+=UV.x*.048*sin(phase*.36-5.*UV.x);}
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
 vec2 q=uv*vec2(31.,39.);
 q.x+=.5*mod(floor(q.y),2.);
 float seed=hash(floor(q));
 vec2 cell=fract(q)-.5;
 float detail=1.-smoothstep(.32,1.,length(fwidth(q)));
 float seam=band(cell.x+.91*cell.y*cell.y-.28,.055)*detail;
 float ray=pow(.5+.5*cos(UV.y*(part==1?100.53:150.8)+sin(UV.x*3.)*.4),5.);
 float edge_light=smoothstep(.93,1.,UV.x);
 vec3 color=pigment.rgb;
 float ink=0.,foil=.64;
 if(morph<6){
  float bar=x+.032*y-.022*y*y+.013*grain;
  ink=max(max(band(bar-.378,.044),band(bar-.094,.051)),max(band(bar+.215,.065),band(bar+.467,.026)));
  if(morph==1){ink=0.;color=mix(vec3(.77,.68,.58),vec3(.97,.314,.014),smoothstep(.29,.78,y+.96*x+.15*grain));}
  if(morph==2){ink=.41+.51*ink;foil=.34;}
  if(morph==3)ink=smoothstep(.42,.56,.49*noise(uv*9.)+.33*noise(uv*21.)+.18*grain+.19*ink);
  if(morph==4)ink*=.16;
  if(morph==5)ink=max(ink,.29*band(bar+.053,.023));
  if(part==2||part==3){
   float sail=band(UV.y-(part==2?.52:.425),.087);
   if(morph==0||morph==5)ink=mix(ink,sail,smoothstep(.03,.52,UV.x));
   if(morph==4)ink*=.24;
   color=mix(color,vec3(.068,.25,.39),.29*UV.x);
  }
  if(part==1) ink*=.28;
  color=mix(color,vec3(.012,.009,.018),ink*.978);
 }else{
  vec2 P=uv+vec2(.012,-.012);
  float outer=length(P*vec2(1.03,1.));
  float fin=smoothstep(.458,.585,outer);
  float cheek=smoothstep(.22,.374,x);
  float warp=noise(uv*vec2(7.,12.))-.5;
  float wisp=noise(uv*vec2(14.,29.))-.5;
  vec2 p=P+vec2(.027*noise(uv*18.),.031*warp+.011*wisp);
  float face=sin(106.*length(p-vec2(.389,.063))+2.*warp+1.4*wisp);
  float tide=p.y*109.+2.9*warp+.73*sin(17.*x+8.*y)+1.36*sin(y*13.+x*7.);
  float ribbon=sin(tide+fin*(11.*x*sign(y)+3.*y));
  float flow=smoothstep(-.14,.31,mix(ribbon,face,cheek));
  vec3 turquoise=mix(vec3(.004,.57,.52),vec3(.036,.24,.89),fin*.78+abs(y)*.16);
  vec3 honey=mix(vec3(.82,.31,.029),vec3(.99,.55,.055),cheek);
  if(morph==6){
   // S. discus: the first, fifth and ninth bars dominate.
   float axis=(x+.014*sin(y*4.)+.006*warp+.056)*9.4;
   float bars=band(fract(axis+.5)-.5,.094);
   ink=max(.24*bars,max(band(axis-4.,.266),max(band(axis,.419),band(axis+4.,.219))));
   color=mix(vec3(.265,.057,.026),honey,smoothstep(-.19,.49,x));
   color=mix(color,turquoise,flow*(.54+.43*max(fin,cheek)));
   color=mix(color,vec3(.008,.005,.012),ink*.988);
   foil=.12+.59*flow;
  }
  if(morph==7){
   float striae=sin(tide*.82+3.1*wisp+1.8*noise(uv*vec2(9.,25.)));
   float blue=smoothstep(-.42,.11,mix(striae,face,cheek));
   color=mix(vec3(.48,.012,.005),turquoise,blue);
   foil=.075+.72*blue;
  }
  if(morph==8){
   color=mix(vec3(.008,.115,.59),pigment.rgb,.92-.46*fin+.035*flow-.24*abs(y));
   foil=.6+.17*flow;
  }
  if(morph==9||morph==11){
   vec2 d=spots(p*vec2(16.,18.)+.45*vec2(wisp,warp)+.129*grain);
   float lace=1.-smoothstep(.089,.254,d.y-d.x+.084*wisp);
   float ring=(1.-smoothstep(.081,.159,abs(d.x-.279+.09*wisp)))*smoothstep(.11,.37,.5+wisp);
   float mask=morph==11?ring:clamp(lace+.09*wisp,0.,1.);
   mask=mix(mask,flow,max(fin,cheek));
   vec3 cream=mix(vec3(.87,.77,.52),vec3(.16,.63,.73),max(fin,.67*smoothstep(-.25,.53,y)));
   vec3 red=mix(vec3(.59,.012,.002),honey,cheek*.79);
   color=morph==11?mix(cream,red,mask):mix(red,cream,mask);
   foil=.058+.39*(morph==11?1.-mask:mask);
  }
  if(morph==10){
   color=mix(vec3(.66,.009,.002),vec3(.95,.117,.006),.54+warp*.35-.43*abs(y));
   color=mix(color,vec3(.97,.69,.42),smoothstep(.265,.476,x+.023*grain));
   foil=.086;
  }
  if(part==2||part==3){
   float edge=band(outer-.581,.017);
   if(morph==6||morph==7||morph==8) color*=1.-.83*edge;
   color+=vec3(.088,.048,.019)*edge_light;
  }
  if(part==1||part==4){
   ink=0.;foil=.1;
   color=mix(vec3(.22,.113,.059),vec3(.91,.49,.16),ray);
   if(morph==8) color=vec3(.084,.39,.64);
  }
 }
 if(part==0){
  color*=clamp(.98+.13*y-.27*y*y+.068*(grain-.5),.5,1.1)*(1.-.32*seam);
  float gill=band(x-.231-.125*y*y,.006)*(1.-smoothstep(.45,.64,abs(y)));
  color*=1.-gill*.62;
  n=normalize(n+vec3(cell*.19*detail,0.));
 }else{
  color*=mix(.48,.84,float(morph>=6))+.39*ray+.09*edge_light;
  foil*=.36+.42*ray;
  if(morph==2) color+=vec3(.046,.078,.103)*edge_light;
  if(part>=5&&morph!=2) color=mix(color,morph>=6?vec3(.78,.165,.039):vec3(.53,.83,.97),.78);
 }
 vec3 l=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
 float flux=radiance*key_light.w/(1.+.037*dot(l,l));
 vec3 h=normalize(VIEW+normalize(l));
 float catch_light=max(0.,dot(n,h));
 float facing=clamp(dot(n,VIEW),0.,1.);
 float hue=smoothstep(.16,.92,1.-facing+.19*seed+.19*y);
 vec3 film=mix(vec3(.055,.91,.79),vec3(.26,.31,1.),hue);
 float shimmer=(.24+.43*seed+.27*seam+.17*(.5-length(cell)))*detail+.5*(1.-detail);
 float tilt=.81*pow(catch_light,3.)+.39*pow(max(0.,1.-abs(.62-facing+.14*y+.17*x)),8.);
 float border=1.-smoothstep(.01,.38,abs(dot(n,VIEW)));
 ALBEDO=color*.68*(.71+.25*max(0.,n.z)+.17*max(0.,n.y)+.17*grain-.31*border);
 if(part==0) ALBEDO+=vec3(.061,.13,.14)*shimmer*foil*detail*(1.-ink);
 EMISSION=.088*color+film*key_rgb*flux*(tilt+.3*border)*foil*1.14*shimmer*(1.-ink*.94);
 ROUGHNESS=.43+.21*ink; SPECULAR=.28;
 ALPHA=part==0||part>=5?1.:(part==4?.16+.27*ray:mix(morph>=6?.995:.91,(morph>=6 && part!=1?.74:.39)+.23*ray,UV.x));
}
