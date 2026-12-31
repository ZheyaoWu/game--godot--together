shader_type spatial;
render_mode cull_disabled;
uniform int species;
uniform int part;
uniform bool royal;
uniform float phase;
uniform float power;
uniform float steering;
uniform vec3 spine;
uniform float fold;
#include "res://pearl.gdshaderinc"
uniform float flare;
uniform float gape;
uniform float belly;
uniform float stroke;
uniform float lustre;
uniform bool mature;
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
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
	separation=1.;
	if(part<=4) separation=fish_relief(VERTEX,NORMAL,part==0,UV.yx,.208+3.*VERTEX.y*VERTEX.y,phase,19.);
 p=VERTEX;
 yaw=normalize(MODELVIEW_MATRIX[0].xyz).z;
 if(part==3){
  VERTEX.y*=1.-(.22+.17*fold)*(1.-flare)*UV.y;
  VERTEX.x+=.003*cos(100.53*UV.x)*UV.y;
 }
 if(part==1||part==2){
  float relax=(1.-flare)*UV.y;
  VERTEX.y*=1.-(.29+.14*fold)*relax;
  VERTEX.x-=.038*relax;
  VERTEX.z+=UV.y*UV.y*(.012+.013*fold)*sin(phase*.78+p.x*7.-UV.y*1.7);
 }
 if(part==4) VERTEX.z+=.049*UV.y*UV.y*sin(stroke-UV.y*1.94+UV.x*1.7);
 if(part==10){
  VERTEX.y+=UV.y*(.016*sin(stroke-.72-UV.y*1.9)+.034*fold);
  VERTEX.z+=.016*sin(stroke-UV.y*2.1)*UV.y*UV.y;
 }
 if(part>=7&&part<=9){
  float hinge=smoothstep(.392,.555,p.x);
  VERTEX.y+=hinge*gape*(part==7?.062:part==8?-.069:0.);
  VERTEX.x-=hinge*gape*.033;
 }
 if(part==5){
  float t=2.*UV.x-1.;
  float hinge=smoothstep(.392,.555,.555-.156*t*t);
  float move=gape*hinge;
  VERTEX.y+=move*mix(-.069,.062,UV.y);
  VERTEX.x-=move*.033;
 }
 if(part==0){
 float lip=smoothstep(.392,.555,p.x);
 bool lower=UV.y>.5 && UV2.x+UV2.y==0.;
 if(!lower) lip*=1.-smoothstep(-.032,.016,p.y)*(1.-smoothstep(.48,.546,p.x));
 float gut=smoothstep(-.072,.048,p.x)*(1.-smoothstep(.095,.271,p.x));
 VERTEX.y-=belly*.032*gut*smoothstep(.01,.09,-p.y);
 VERTEX.z*=1.+.09*belly*gut;
 VERTEX.y+=lip*gape*(lower?-.069:.062);
 VERTEX.x-=.033*lip*gape;
 }
 if(part<4){
 // Integrate tangent angles, preserving arc length through the peduncle.
 // Use the same curve for the trunk and all three median fins.
 float reach=max(0.,.15-VERTEX.x);
 if(reach>0.){
  vec2 path=vec2(.15,0.);
  vec2 tangent=vec2(1.,0.);
  for(int j=0;j<6;j++){
   float s=reach*(float(j)+.5)/6.;
   float lag=spine.x*smoothstep(.0,.34,s)
     +(spine.y-spine.x)*smoothstep(.28,.79,s)
     +(spine.z-spine.y)*smoothstep(.7,1.16,s);
   float wave=phase*.78+(.15-s)*5.6;
   float angle=lag+(.046+.74*power)*s*cos(wave)+.19*flare*s*cos(stroke*.66-s*4.);
   tangent=vec2(cos(angle),sin(angle));
   path-=tangent*(reach/6.);
  }
  VERTEX.xz=path+vec2(-tangent.y,tangent.x)*VERTEX.z;
  NORMAL.xz=mat2(tangent,vec2(-tangent.y,tangent.x))*NORMAL.xz;
 }
 }
}
float tissue(vec2 uv){
 vec2 q=floor(uv),t=smoothstep(vec2(0.),vec2(1.),fract(uv));
 return mix(mix(hash(q),hash(q+vec2(1.,0.)),t.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),t.x),t.y);
}
float clay_grain(vec2 coord){
 vec2 g=coord*147.;
 vec3 h=fract(floor(g).xyx*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 return (fract((h.x+h.y)*h.z)-.5)*(1.-smoothstep(.3,1.,length(fwidth(g))));
}
// Broad reflection from many differently oriented platelets. Colour pairs
// are art direction, not measured spectra. Use the existing tank/field key.
vec3 satin(vec3 normal,vec3 eye,vec3 pos,mat4 camera,vec2 skin,float scale_seed,float relief,float pigment){
 vec3 l=(camera*vec4(key_light.xyz,distant_key?0.:1.)).xyz;
 if(!distant_key) l-=pos;
 float flux=key_light.w*clamp(radiance,0.,1.6)/(1.+(distant_key?0.:.021*dot(l,l)));
 l*=inversesqrt(max(.00001,dot(l,l)));
 vec3 h=l+eye;
 h*=inversesqrt(max(.00001,dot(h,h)));
 float nl=max(0.,dot(normal,l));
 float nv=clamp(dot(normal,eye),0.,1.);
 float nh=clamp(dot(normal,h),0.,1.);
 float face=smoothstep(-.09,.08,skin.y);
 float fleck=clay_grain(skin*3.43)+.42*clay_grain(skin*1.93);
 float cloud=tissue(skin*vec2(14.,22.)+markings.z);
 float shift=smoothstep(.09,.78,.68*(1.-nv)+.35*(1.-nl)+.25*(1.-dot(h,eye))+.2*cloud+.09*(scale_seed-.5));
 vec3 a=vec3(.035,.65,.49), b=vec3(.08,.28,.98);
 float strength=.58;
 if(species==1){
  a=vec3(.94,.82,.69); b=vec3(.52,.88,1.);
  strength=.11+.87*smoothstep(.78,.95,scale_seed);
 }else if(species==2){
  a=vec3(.96,.42,.07); b=vec3(.88,.72,.25);
  strength=.18+.33*smoothstep(.18,.62,pigment);
 }else if(species==3){
  a=vec3(.49,.42,.18); b=vec3(.42,.57,.36); strength=.14;
 }else if(species==4){
  a=vec3(.09,.31,.86); b=vec3(.08,.79,.92);
  strength=.58+.27*face;
 }else if(species==5){
  a=vec3(.22,.43,.87); b=vec3(.61,.82,1.);
  strength=.38+.43*relief;
 }else if(species==6){
  a=mix(vec3(.97,.56,.12),vec3(.025,.72,.63),smoothstep(-.036,.055,skin.y+.103*(cloud-.5)));
  b=vec3(.022,.54,1.);
  strength=.82;
 }else if(species==7){
  a=vec3(.045,.78,.21); b=vec3(.015,.55,.83); strength=.81;
 }else if(species==8){
  a=vec3(.56,.52,.21); b=vec3(.09,.59,.73); strength=.43;
 }
 float coat=(.61+.39*relief)*(.76+.4*scale_seed+.67*fleck);
 // Tilted scale fields, a broad reflected lobe with a moving shoulder.
 float broad=.15+.42*nl+.48*pow(nh,7.);
 float sweep=1.-abs(1.46*nv-.64*nl-.42+.16*sin(skin.x*6.+cloud*1.7)+skin.y*.97);
 broad+=.75*smoothstep(.48,1.,sweep);
 float back=smoothstep(-.084,.025,skin.y);
 float cheek=smoothstep(.16,.32,skin.x)*(1.-smoothstep(.43,.535,skin.x));
 float flank=1.-smoothstep(.052,.126,abs(skin.y));
 float zone=.31+.53*back+.37*flank+.24*cheek;
 if(species==1) zone=.54+.65*flank;
 if(species==2||species==3) zone*=.76;
 if(species==5||species==6||species==4) zone+=.15*back+.21*cheek;
 if(species==7) zone=.64+.74*flank;
 if(species==8) zone+=.31*cheek;
 strength*=zone;
 float visibility=smoothstep(.0,.26,nv)*smoothstep(-.09,.28,nl);
 float path=1.-sweep;
  float spec=exp(-path*path*15.)*(.49+.51*relief);
  vec3 iridescence=mix(a,b,smoothstep(.01,.74,shift+.14*spec));
  vec3 flash_color=mix(iridescence,b,.35)*(.78+.46*scale_seed);
  return key_rgb*strength*flux*coat*visibility*(.29+.69*lustre)*
         (iridescence*(.66*broad)+flash_color*spec*.52);
}

void fragment(){
 float x=p.x,y=p.y;

 vec3 base=vec3(.12,.32,.38), ink=vec3(.016,.051,.09), gem=vec3(.12,.93,1.),trim=vec3(1.,.39,.09);
 if(species==1){base=vec3(.34,.2,.17);ink=vec3(.072,.033,.046);gem=vec3(.73,.98,1.);trim=vec3(.79,.33,.19);}
 if(species==2){base=vec3(.22,.18,.13);ink=vec3(.065,.046,.032);gem=vec3(1.,.84,.32);trim=vec3(1.,.56,.08);}
 if(species==3){base=vec3(.52,.48,.32);ink=vec3(.105,.1,.067);gem=vec3(.7,.75,.44);trim=vec3(.75,.62,.37);}
 if(species==4){base=vec3(.14,.29,.48);gem=vec3(.07,.66,1.);trim=vec3(1.,.26,.075);}
 if(species==5){base=vec3(.26,.42,.56);gem=vec3(.16,.56,1.);trim=vec3(.84,.92,1.);}
 if(species==6){base=vec3(.28,.45,.4);gem=vec3(.12,.96,.82);trim=vec3(.98,.68,.23);}
 if(species==7){base=vec3(.135,.32,.23);gem=vec3(.08,.68,.98);trim=vec3(1.,.66,.16);}
 if(species==8){base=vec3(.39,.46,.37);gem=vec3(.24,.65,1.);trim=vec3(.98,.88,.65);}
 vec3 c=base;
 float mottling=tissue(p.xy*vec2(74.,103.))-.5;
 float micro=(tissue(p.xy*460.)-.5)*(1.-smoothstep(.2,1.1,length(fwidth(p.xy))*460.));
 float firelight=0.;
 float sweep=.5+.5*cos(1.5*yaw+3.8*x+6.*y);
 float mask=0.;
 float plate_seed=.5, raised=.5;
 vec2 skin=p.xy;
 float glint=0.;
 float edge=1.-abs(dot(normalize(NORMAL),VIEW));
 if(part==10){
  float rib=pow(.5+.5*cos(31.416*UV.x+.3*sin(UV.y*5.)),5.);
  c=mix(base,trim,.23+.43*rib);
  c*=.57+.41*UV.y+.11*mottling;
  glint=.15+.35*rib;
 }else if(part>=7){
 if(part==9&&gape>.07)discard;
 c=part==9?vec3(.055,.029,.034):mix(base,vec3(.71,.48,.43),.47+.21*sin(48.*UV.x));
 c*=.73+.16*cos(UV.y*6.283)+.19*mottling+.09*micro;
 c*=.6+.4*smoothstep(.0,.35,sin(3.14159*UV.x));
 c*=1.-.53*flecks(vec2(UV.x*36.,UV.y*3.),.37,.23,.19);
 }else if(part==5){
 float gum=pow(abs(2.*UV.y-1.),4.);
 c=mix(vec3(.085,.027,.037),vec3(.56,.22,.16),gum)*smoothstep(.01,.35,gape);
 }else if(part==0||part==6){
 if(part==6) x+=.387;
 // Staggered rhombi follow the body. The same cell drives pigment and reflection.
 // Continue scales round the crown rather than stretching a side projection.
 float crown=part==0?smoothstep(.26,.41,x):0.;
 float arc=atan(abs(p.z),p.y+.025)*-.084;
 arc+=.105;
 vec2 head_uv=mix(vec2(x,y),vec2(x-.23*y,arc),crown);
 vec2 tile=head_uv*vec2(43.,49.);
 tile+=vec2(.065*mottling,.089*(tissue(p.xy*39.)-.5));
 tile.y+=.12*sin(x*15.)+.11*sin(y*43.+x*11.);
 tile.x+=.135*sin(44.*y+9.*x);
 vec2 lattice=vec2(tile.x+tile.y,tile.x-tile.y);
 vec2 cell=floor(lattice);
 vec2 local=fract(lattice)-.5;
 float aa=clamp(length(fwidth(lattice))*.16,.018,.4);
 float edge_d=max(abs(local.x),abs(local.y))+.19*dot(local,local)+.042*sin(6.*(local.x+local.y));
 edge_d+=.037*mottling;
 float plate=1.-smoothstep(.485-aa,.525+aa,edge_d);
 float grain=hash(cell+markings.z);
 float resolved=1.-smoothstep(.18,.84,length(fwidth(lattice)));
 skin=head_uv;
 plate_seed=mix(.5,grain,resolved);
 float facet=mix(.59,plate*(.72+.28*cos(4.*(local.x+local.y))),resolved);
 plate=mix(.82,plate,resolved);
 raised=plate;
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
   float col=cell.x+cell.y;
   float row=cell.x-cell.y;
   float diagonal=mod(col+row*.73+markings.z,5.7);
   float train=1.-smoothstep(.34,1.34,abs(diagonal-2.85));
   float spread=(1.-smoothstep(-.42,.22,x));
   float belt=1.-smoothstep(.019,.067,abs(y-.015));
   float chance=belt*(.042+.96*train)*(.24+.86*spread)*markings.x;
   chance+=.23*spread*(1.-smoothstep(.004,.014,abs(y)));
   float cluster=hash(vec2(floor((col+row*.45)/5.),floor(row*.25))+markings.z);
   chance*=mix(.52+cluster,1.,markings.y);
   float offset=hash(cell+4.9);
   float d=max(abs(local.x+.17*(offset-.5)),abs(local.y-.065))+.25*dot(local,local);
   float radius=.33+.245*offset+.16*mottling;
   mask=mix(chance*radius*radius*.62,step(grain,chance)*(1.-smoothstep(radius-aa,radius+aa,d))*plate,resolved);
   float head=smoothstep(.17,.32,x);
   vec2 freckles=head_uv*vec2(33.,45.)+.27*vec2(mottling,tissue(head_uv*60.)-.5);
   float pore=flecks(freckles,.51+.23*markings.x,.18,.197);
   float lace=tissue(head_uv*vec2(45.,60.)+mottling*.65);
   float maze=smoothstep(.52,.67,lace)*smoothstep(.012,.075,y)*(.77+.23*plate);
   mask=mix(mask,max(pore,maze),head);
   c=mix(c,vec3(.55,.61,.62),.69*smoothstep(.01,.085,-y));
   c=mix(c,vec3(.28,.4,.37),.35*head);
   c*=1.-.29*smoothstep(.015,.09,-y)*head;
   gem=mix(vec3(.09,.62,1.),vec3(.16,1.,.69),sweep);
   glint=(.055+.36*sweep)*(.31+.69*facet)*(.52+.48*side);
   firelight=mix(royal?.10:.04,step(royal?.90:.96,grain),resolved)*facet*flank*side*
    (.20+.57*sweep)*(1.-mask);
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
  if(part==0) glint*=1.-smoothstep(.37,.5,x);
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
 glint+=.56*gold;
 }
 c=mix(c,ink,smoothstep(.28,.35,x)*(1.-smoothstep(.009,.022,abs(y-.17*(x-.26)))));
 glint+=.14*seed;
 }
 if(species<4){
  float pepper=flecks(vec2(31.*x,41.*y),markings.x*.46,markings.y,.16);
  c=mix(c,ink,pepper*.68);
 }
 if(species==4||species==5||species==7){
  c=mix(c,ink,.48*flecks(vec2(36.*x,43.*y),markings.x*.27,markings.y,.13));
 }
 c*=mix(.83+.15*plate+.063*grain,.93+.06*plate+.045*grain,crown);
 if(mature&&x>.2){
  float wrinkle=sin(276.*y+13.*x+2.4*sin(44.*x+27.*y));
  c*=1.-.15*smoothstep(.025,.074,-y)*(.5+.5*wrinkle);
 }
 if(part==6)c*=1.-.52*smoothstep(.81,1.,UV.x);
 if(part==0){
  float root=smoothstep(.63,.75,-x);
  float rays_in_skin=cos(atan(y,max(.02,-x-.58))*30.);
  c*=1.-root*(.23-.16*rays_in_skin);
  c=mix(c,ink,root*.44*flecks(vec2(x*54.,y*47.),.59,.28,.24));
 }
 // Subtle relief at individual scale rims, taper away below pixel size.
 float relief=plate*(1.-aa*2.)*(1.-.55*smoothstep(.14,.33,x));
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(local.x+local.y,local.x-local.y,0.)*.095*relief);
 c*=.94+.135*mottling+.103*micro+.08*(facet-.5);
 c*=.65+.35*smoothstep(-.098,.024,y);
 if(part==0){
  float socket=length(vec2(x-.463,y-.006+.23*(x-.463)));
  c*=.47+.53*smoothstep(.018,.042,socket+.004*mottling);
  float t=clamp((.555-x)/.156,0.,1.);
  float line=y+.019+.053*t-.017*pow(t,4.)-.002*cos(8.*sqrt(t));
  float lip_shadow=(1.-smoothstep(.005,.025,abs(line)))*smoothstep(.376,.42,x);
  c*=1.-.8*lip_shadow;
  float jawline=y+.078-.47*(x-.37)*(x-.37)+.002*mottling;
  c*=1.-.37*exp(-abs(jawline)*212.)*smoothstep(.29,.38,x);
 }
 glint+=facet*.042*(1.-mask);
 }else if(species==6){
  float v=UV.y;
  float ray=UV.x*(part==1?rays:part==2?round(rays*.61):part==3?16.:15.)+.066*sin(18.*UV.x+9.*v)+.023*sin(351.*UV.x);
  ray+=.085*sin(23.*UV.x+4.*v)+.042*mottling;
  float r=fract(ray+.032*sin(v*9.));
  float rib=pow(.5+.5*cos(6.283*r),3.);
  float veil=sin(3.14*v);
  float dotting=flecks(vec2(ray,v*8.),.51,.54,.14);
  if(part==1){
   c=mix(vec3(.62,.48,.41),vec3(.18,.12,.16),smoothstep(.12,.91,v));
   c+=vec3(.27,.28,.29)*rib;
   c*=1.-.77*dotting*(1.-smoothstep(.31,.57,v));
   glint=.047*veil+.14*rib*v;
   if(markings.w>0.) c=mix(c,vec3(.94,.64,.32),.65*(1.-smoothstep(.035,.085,abs(UV.x-markings.w)))*veil);
   float rim=smoothstep(.939,.989,v);
   c=mix(c,mix(vec3(.99,.95,.96),vec3(.95,.21,.12),1.-smoothstep(.0,.115,UV.x)),rim);
  }else if(part==2){
   c=mix(vec3(.59,.62,.54),vec3(.15,.71,.86),v)*(1.-rib*.73);
   c*=1.-.6*dotting*(1.-smoothstep(.2,.57,v));
   glint=.32*veil*(1.-rib);
  }else if(part==3){
   float stripe=smoothstep(.19,.39,r)*(1.-smoothstep(.69,.84,r));
   c=mix(vec3(.2,.16,.18),vec3(.62,.72,.67),stripe*(1.-.51*v));
   c+=.08*rib+.038*sin(ray*39.);
   c*=1.-.66*dotting;
   glint=.29*stripe*veil;
   c=mix(c,vec3(.97,.17,.075),smoothstep(.89,.959,v+.015*cos(6.283*ray)));
   firelight=.1*smoothstep(.92,.97,v);
  }else{
   c=mix(vec3(.56,.21,.12),vec3(.94,.54,.32),veil)+.12*rib;
   c*=1.-.58*dotting;
  }
  if(royal)glint+=.11*veil;
 }else if(species>=4){
  float v=UV.y;
  float count=part==1?rays:(part==2?round(rays*.61):part==4?15.:16.);
  float ray=UV.x*count;
  float rib=pow(.5+.5*cos(ray*6.283),2.);
  float tip=v+.009*cos(ray*6.283);
  float band=smoothstep(.06,.54,v)*(1.-smoothstep(.79,.94,v));
  c=mix(ink,base,.14+.44*band);
  glint=(.09+.74*band)*(.21+.79*rib);

  if(species==4&&part!=2){
   c=mix(c,trim,smoothstep(.74,.81,tip));
   glint*=1.-smoothstep(.68,.76,v);
  }else if(species==5&&part==3){
   c=mix(ink,vec3(.53,.42,.34),.55*band);
   glint*=.48;
  }else if(species==7){glint*=.62;}
  if(part==4){
    c=mix(base,vec3(1.,.32,.12),species==4?1.-smoothstep(.19,.66,v):.12);
    if(species==5) c*=.65+.35*sin(23.*v);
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
 if(part>=1&&part<=4){
  float v=UV.y;
  float count=part==1?rays:part==2?round(rays*.61):part==3?16.:15.;
  float ray=UV.x*count+.045*sin(v*9.+UV.x*24.);
  float fibre=sin(ray*37.7+sin(55.*UV.x+4.*v));
  float veins=tissue(vec2(ray*12.,v*7.));
  float split=abs(fract(ray+.5)-.5)-.19*smoothstep(.49,.97,v);
  float filaments=1.-smoothstep(.012,.085,abs(split));
  c*=.79+.12*veins+.064*fibre+.094*micro+.16*mottling+.25*filaments;
  c+=vec3(.078,.119,.114)*filaments*smoothstep(.32,.95,v);
  glint+=.18*filaments;
  c*=.63+.37*smoothstep(.0,.36,v);
  glint*=.46+.45*veins;
  if(part==3){
   c*=.87+.17*cos(3.2*v-1.);
   float bridge=(1.-smoothstep(.66,.794,-p.x))*(1.-smoothstep(.046,.117,abs(y)));
   c=mix(c,base*(.63+.25*cos(ray*6.283)),bridge*.9);
   glint*=1.-bridge;
  }
 }
 float flash=.52+.34*sweep+.12*edge;
 vec3 sheen=mix(gem,vec3(.36,.58,1.),edge*.35);
 if(species>=4){
  flash=(.45+.55*sweep)*(.76+.24*flare);
  sheen=mix(gem,vec3(.2,.52,1.),.36*edge);
  c*=.91+.09*flare;
 }else if(royal) sheen=mix(sheen,vec3(1.,.79,.29),.35+.35*sin(x*24.));
 glint*=.24+1.07*lustre;
 c=mix(c,sheen,clamp(glint*flash,0.,1.)*((part==0||part==6)?.28:1.));
 c=mix(c,vec3(1.,.42,.035),firelight);
 // Overlap the fin membrane and the end of the caudal peduncle in one
 // continuous pigment field, evaluated in rest space on both surfaces.
 if((part==0||part==3)&&x<-.57){
  float t=smoothstep(.59,.743,-x+.28*abs(y));
  float joint=part==0?t:(1.-smoothstep(.73,.828,-x))*(1.-smoothstep(.081,.153,abs(y)))*(1.-smoothstep(.78,.94,UV.y));
  float angle=atan(y,max(.018,-x-.56));
  float beam=.5+.5*cos(31.*angle+.15*sin(x*131.)+.32*mottling);
  float pin=flecks(vec2(x*59.,y*64.),.48,.31,.16);
  vec3 root_color=mix(base,ink,.18+.61*beam*t);
  root_color*=1.+.2*mottling+.085*micro-.59*pin;
  c=mix(c,root_color,joint);
  glint=mix(glint,.11*(1.-beam),joint);
  firelight*=1.-joint;
  NORMAL=normalize(mix(NORMAL,VIEW,joint*.93));
 }
 float value=dot(c,vec3(.21,.72,.07));
 c=mix(vec3(value),c,1.19)*1.045;
 ALBEDO=pow(max(vec3(0.),c),vec3(2.1));
 float tooth=clay_grain(p.xy); ALBEDO*=1.+.105*tooth; ROUGHNESS=.72; SPECULAR=.16;
 METALLIC=.105;
 vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
 vec3 reflected=pearl_flash(vec2(x*2.56,y*2.48),n,VIEW,VERTEX,VIEW_MATRIX,gem,sheen,glint,part==0?.36:.14);
 EMISSION=vec3(1.,.42,.045)*firelight*radiance*.45+ALBEDO*.145+reflected*(.66+.17*flare)+sheen*glint*flash*clamp(radiance,0.,1.6)*.13;
 if(part==0||part==6){
  float reserve=(1.-mask)*smoothstep(.07,.27,value);
  if(species==4) reserve*=1.-smoothstep(.2,.5,c.r-c.b);
  if(species==7) reserve*=1.-smoothstep(.14,.48,c.r-c.b);
  if(species==0) reserve*=1.-smoothstep(.1,.4,c.r-c.b);
  float coat=reserve*smoothstep(-.725,-.58,x);
  vec3 layer=satin(n,VIEW,VERTEX,VIEW_MATRIX,skin,plate_seed,raised,value);
  EMISSION=EMISSION*(.68+.24*reserve)+layer*coat;
  ALBEDO*=1.+.29*clay_grain(skin*3.43)*coat;
  float pearl=pow(max(0.,.5+.5*cos(24.*y+4.3*x+1.6*yaw+plate_seed*.54)),2.);
  EMISSION+=layer*coat*pearl*(.12+.27*raised);
  if(species==6||species==7) EMISSION*=.88;
  ROUGHNESS=clamp(.84-.17*lustre+.06*tooth,.63,.91);
  SPECULAR=.12;
  METALLIC=.045;
 }
 if(part==0){
  ALBEDO=mix(ALBEDO,vec3(.008,.013,.015),UV2.x)+UV2.y*vec3(.081,.087,.063);
  EMISSION*=1.-UV2.x;
 }
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	if(part<=4) wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,part==0,UV.yx,vec2(33.,47.),19.);
}
