shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
uniform float sun_x=0.;
float rand2(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1031,.11369,.13787));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float grain(vec2 u){
	vec2 id=floor(u), r=fract(u);
	r=r*r*(3.-2.*r);
	return mix(mix(rand2(id),rand2(id+vec2(1,0)),r.x),mix(rand2(id+vec2(0,1)),rand2(id+vec2(1)),r.x),r.y);
}

#include "res://district.gdshaderinc"
varying flat vec2 bays;
varying vec3 pos;
varying vec3 local;
varying vec3 norm;
varying flat vec4 info;
float hash(vec2 p){return fract(sin(dot(p,vec2(27.34,74.56)))*13754.17);}
void vertex(){
	pos=((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-district.xyz)/district.w;
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz))/district.w;
	float height=max(.8,dim.y-2.975);
	float span=abs(NORMAL.z)>.5?dim.x:dim.z;
	bays=vec2(max(3.,round(span/(.95+.53*INSTANCE_CUSTOM.r))),max(1.,round(height/1.82))/height);
	norm=MODEL_NORMAL_MATRIX*NORMAL;
	info=INSTANCE_CUSTOM;
	local=VERTEX;
}
void fragment(){
	vec3 n=normalize(norm);
	vec2 uv=vec2(abs(n.z)>.5?pos.x:pos.z,pos.y)/vec2(.85+info.r*.67,1.63+info.g*.34);
	if(info.a<.24)uv=vec2(((abs(n.z)>.5?local.x:local.z)+.5)*bays.x,(pos.y+41.025)*bays.y);
	vec2 id=floor(uv);
	vec2 edge=abs(fract(uv)-.5);
	vec2 aa=min(fwidth(uv)*.44,vec2(.29));
	vec2 panes=1.-smoothstep(vec2(.34,.29)-aa,vec2(.34,.29)+aa,edge);
	float window=panes.x*panes.y;
	if(info.a<.24 && info.b>.53)window=1.-smoothstep(.423,.48,max(edge.x,edge.y));
	float fac=hash(id+info.xy*17.);
	float strip=hash(vec2(id.y,info.r));
	float lights=1.-smoothstep(.11,.9,day-gold*.31);
	vec3 warm=mix(vec3(.98,.46,.146),vec3(1.,.86,.52),hash(floor(id*.5)));
	if(strip>.68) warm=vec3(.56,.83,1.);
	vec3 wall=mix(vec3(.009,.013,.032),mix(vec3(.105,.17,.27),vec3(.49,.54,.58),info.g),day);
	wall*=.64+.39*info.r+.3*n.z;
	float glass=.48+.3*info.b+.12*fac+.16*strip;
	vec3 c=wall*mix(.62,glass,window);
	float level=smoothstep(-40.,22.,pos.y);
	vec3 sky=mix(vec3(.032,.098,.153),vec3(.53,.82,.99),level*.87);
	sky+=vec3(.18,.134,.098)*smoothstep(.41,.75,sin(.23*pos.y+info.r*21.))*level;
	vec3 stone=mix(vec3(.22,.32,.4),vec3(.98,.75,.5),info.r)*(.6+.31*level);
	if(info.b>.53){
		float mullion=1.-smoothstep(.36,.49,edge.x);
		stone=mix(sky*.44,sky,mullion*(.74+panes.y*.26));
	}else if(info.b<.23){
		stone*=.79+.26*panes.y;
	}
	vec3 sunlit=mix(stone,sky*(.64+fac*.33),window);
	c=mix(c,sunlit*(.79+.24*n.z),day*.89);
	c+=gold*window*vec3(.56,.21,.06)*info.b*max(0.,n.z);
	// Shaded reveals and blinds. Keep fine detail below the pixel limit.
	float fine=1.-smoothstep(.13,.64,max(aa.x,aa.y)*2.);
	float reveal=smoothstep(.195,.3,edge.y);
	float blind=step(.67,hash(id+info.y*64.))*smoothstep(.13,.3,fract(uv.y)-.27);
	c*=1.-fine*window*(.26*reveal+.29*blind);
	c+=fine*window*day*vec3(.08,.125,.147)*smoothstep(.27,.34,edge.x);
	float lit=smoothstep(.65,.72,fac*.79+strip*.45+.041*sin(TIME*.11+fac*98.));
	vec3 led=info.g<.28?vec3(.025,.71,1.):info.g<.52?vec3(.32,.14,1.):info.g<.78?vec3(.035,.99,.8):vec3(1.,.1,.37);
	warm=mix(warm,vec3(.11,.49,.98),step(.55,info.r)*.67);
	c+=warm*window*lit*lights*(.22+.43*info.b)*(1.-.76*quiet);
	float led_level=lights*(1.-.69*quiet);
	float line=abs(n.z)>.5?local.x:local.z;
	float vertical=pow(abs(2.*line),12.);
	float scroll=pos.y*.17+line*3.9+info.b*17.-TIME*.32;
	float pulse=.55+.45*cos(scroll);
	if(info.g>.35 && abs(n.y)<.5){
		float band=pow(max(0.,cos(scroll*1.6)),6.);
		float matrix=smoothstep(.17,.94,band)*window*step(.47,info.b);
		c+=led*led_level*(.018+.105*vertical+.21*matrix+.062*pulse*window);
	}
	// Reflected skyline follows the eye. Give each pane a small variation of tilt.
	if(info.a<.24 && abs(n.y)<.5){
		vec3 view_dir=normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz);
		vec3 ray=reflect(view_dir,n);
		float face=abs(n.z)>.5?ray.x:ray.z;
		float azimuth=face*14.+(fac-.5)*.127+info.r*.41;
		float elevation=ray.y+fac*.018;
		float roof=hash(vec2(floor(azimuth),1.))*.204-.07;
		float reveal_sky=smoothstep(roof-.012,roof+.014,elevation);
		float cloud=grain(vec2(face*8.,elevation*28.));
		vec3 sky_tint=mix(vec3(.22,.36,.54),vec3(.74,.83,.87),cloud);
		vec3 reflected=mix(vec3(.038,.081,.13)*(.61+strip*.5),sky_tint,reveal_sky);
		float storey=smoothstep(-43.,6.,pos.y);
		float facing=clamp(.53*n.z+sun_x*n.x,0.,1.);
		float pool=grain(vec2(pos.x*.024+pos.z*.019,pos.y*.031));
		float shadow=.38+.59*storey+.24*smoothstep(.38,.62,pool);
		float glass_type=info.b>.53?.79:.52;
		float blinds=step(.71,fac)*smoothstep(.2,.62,fract(uv.y));
		vec3 pane=mix(reflected*(.81+.23*fac),vec3(.54,.52,.462),blinds*.66);
		vec3 fabric=mix(c,pane,glass_type*window);
		fabric*=.76+.39*facing+.09*info.r;
		fabric*=1.-.34*window*reveal*fine;
		c=mix(c,fabric*shadow,day);
	}
	if(info.a<.24 && abs(n.y)<.5 && length(VERTEX)<district.w*115.){
		vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
		vec3 r=reflect(-eye,n);
		vec2 side=vec2(abs(n.z)>.5?r.x:r.z,r.y)/max(.25,dot(n,eye));
		vec2 room=fract(uv)+side*.37;
		float inner=step(.08,room.x)*step(room.x,.92)*step(.09,room.y)*step(room.y,.88);
		float shades=step(.59,fac)*step(1.11-.64*fac,fract(uv.y));
		float slat=.75+.24*smoothstep(.21,.89,fract(uv.y*28.));
		vec3 inside=mix(vec3(.074,.06,.044)*(1.-.81*inner),vec3(.29,.256,.215)*slat,shades);
		vec3 outside=city_image(pos+.32*n,r,lights);
		vec3 pane=inside*(.22+.78*day)+outside*(.28+.37*pow(1.-abs(dot(n,eye)),3.));
		float trim=info.b>.53?.46:.343;
		float frame=max(edge.x,edge.y*(info.b>.53?1.:1.17));
		float grout=smoothstep(.477,.497,max(edge.x,edge.y));
		float grainy=grain(pos.xy*9.+pos.z*7.);
		float stain=grain(vec2((pos.x+pos.z)*4.,pos.y*.74));
		vec3 plaster=mix(vec3(.315,.25,.198),vec3(.68,.646,.57),info.g);
		plaster*=.85+.124*grainy+.146*stain-.21*grout;
		float sun=exposure_at(pos+.34*n)*max(0.,dot(n,normalize(vec3(.23+1.19*sun_x,1.,.62+gold*.72))));
		plaster*=vec3(.34,.4,.48)*day+vec3(.058,.072,.101)+day*sun*vec3(1.3,1.14,.98);
		float border=smoothstep(trim-.028,trim,frame)*(1.-smoothstep(trim+.014,trim+.034,frame));
		float rail=(1.-smoothstep(.007,.018,edge.x))*window;
		float recess=smoothstep(.26,.49,fract(uv.y)-.5);
		vec3 surface=mix(plaster,pane+warm*lit*lights*.49*(1.-.6*shades)*(1.-.76*quiet),window);
		surface*=1.-.52*recess-.14*smoothstep(.33,.49,edge.x);
		surface=mix(surface,vec3(.034,.04,.047)*(.29+day),max(border,rail));
		c=mix(c,surface,1.-smoothstep(.08,.42,max(aa.x,aa.y)));
	}
	if(abs(n.y)>.5) c=wall*.55+day*vec3(.095,.092,.085);
	if(abs(n.x)>.5) c*=.69;
	if(info.b>.69 && abs(n.y)<.5){
		c+=window*day*vec3(.045,.09,.126)*(.6+.4*sin(pos.y*.22+pos.x*.05));
	}
	if(info.a>.24 && info.a<.45) c=mix(vec3(.4,.53,.65),led*(1.08+.96*pulse),led_level);
	if(info.a>.45 && info.a<.5) c=info.rgb*(.076+.73*day)*(.69+.27*n.y+.16*n.z);
	if(info.a>.5) c=mix(vec3(.93,.46,.102),vec3(.24,.68,1.),step(.61,info.g))*(.22+lights);
	if(info.a>.9) c=vec3(1.,.025,.013)*(.68+.32*sin(TIME*2.7+info.r*10.));
	float fog=smoothstep(68.,485.,length(VERTEX)/district.w);
	vec3 haze=mix(vec3(.055,.078,.19),vec3(.54,.685,.78),day);
	haze=mix(haze,vec3(.68,.34,.27),gold);
	ALBEDO=mix(c,haze,clamp(.61*fog+.19*rain+.014*quiet,0.,.96));
}
