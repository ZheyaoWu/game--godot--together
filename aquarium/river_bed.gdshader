shader_type spatial;
render_mode cull_disabled;
#include "res://alluvium.gdshaderinc"
#include "res://rock_skin.gdshaderinc"
instance uniform float quarry=-1.;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform int kind=0;
uniform sampler2D bank_map:filter_linear,repeat_disable;
uniform bool shingle=false;
uniform sampler2D coats:filter_nearest,repeat_disable;
uniform vec4 minerals[6];
varying flat int wall;
varying flat int bed_kind;
varying flat float shard;
uniform sampler2D contact_map:filter_linear_mipmap,repeat_disable;
float raise_bed(vec2 uv){
	return textureLod(bank_map,uv,0.).r;
}
instance uniform float wood_age=1.;
uniform vec3 bases[72];
uniform int count;
uniform vec3 light_dye : source_color=vec3(.87,.97,1.);
uniform vec3 center;
varying vec3 p;
varying vec3 local;

void vertex(){
	wall=abs(NORMAL.y)<.5?1:0;
	bed_kind=0;
	shard=0.;
	if(kind==0 && VERTEX.y>0.){
		vec2 uv=VERTEX.xz/vec2(33.98,21.98)+.5;
		VERTEX.y+=raise_bed(uv);
		if(NORMAL.y>.5){
			vec3 d=vec3(1./85.,1./55.,0.);
			NORMAL=normalize(vec3(raise_bed(uv-d.xz)-raise_bed(uv+d.xz),.8,raise_bed(uv-d.zy)-raise_bed(uv+d.zy)));
		}
	}
	if(shingle){
		vec3 c=MODEL_MATRIX[3].xyz-center;
		float phase=float(INSTANCE_ID)*2.4;
		shard=INSTANCE_CUSTOM.r;
		if(shard>.5){
			vec3 axes=abs(VERTEX);
			float cut=max(max(axes.x,axes.z),abs(VERTEX.y+.23*VERTEX.x));
			VERTEX*=.46/max(.31,cut);
			VERTEX.y+=.31*VERTEX.x+.11*VERTEX.z;
		}
		VERTEX*=1.+.16*sin(phase+VERTEX.x*6.+VERTEX.z*3.)+.09*cos(VERTEX.y*11.+phase);
		VERTEX.x+=VERTEX.y*.23*sin(phase);
		NORMAL=normalize(NORMAL+.17*sin(phase+VERTEX.yzx*7.));
		vec2 site=vec2(c.z,-c.x)/vec2(33.98,21.98)+.5;
		bed_kind=int(textureLod(coats,vec2(site.x,site.y/19.),0.).r*255.+.5)-1;
		if(bed_kind==4 || bed_kind==5 || bed_kind==3) VERTEX*=mix(.48,.79,shard);
		VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(0.,raise_bed(site),0.);
	}
	local=VERTEX;
	if(kind==3){
		vec3 v=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-center;
		float phase=dot(v.xz,vec2(.28,.19))+.22*v.y;
		// Common current for stems and their leaves, plus tip flutter.
		float flex=UV2.x*(.083+.43*smoothstep(1.,14.,local.y));
		float flick=UV.y*UV.y*step(UV2.y,5.99)*sin(phase+fract(UV2.y)*6.28+TIME*1.89);
		vec3 flow=vec3(sin(TIME*.79+phase)+.24*sin(TIME*1.26+phase*1.73),0.,
			.51*sin(TIME*.98+phase)+.17*cos(phase*2.7+TIME*.81));
		flow+=vec3(.24,-.073,.16)*flick;
		VERTEX+=transpose(mat3(MODEL_MATRIX))*flow*flex;
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-center;
}
float n(vec2 q){return texture(field,q).r;}
void fragment(){
	vec2 q=(p.xz+p.y*vec2(.17,.15))*.045;
	vec2 drift=vec2(.023,-.017)*TIME;
	float wave=n(q+drift)+n(q.yx*1.32-drift);
	float aa=min(.08,fwidth(wave));
	float lines=1.-smoothstep(.009,.064+aa,abs(wave-1.))+.53*(1.-smoothstep(.003,.034+aa,abs(wave-.84)));
	vec3 dye=COLOR.rgb;
	float rough=.72;
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	float up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.7);
	vec2 spot=vec2(p.z,-p.x)+vec2(.32,-.13)*(26.56-p.y);
	vec2 uv=spot*vec2(.013,.017);
	float a=n(uv+TIME*vec2(.004128,.002736));
	float b=n(uv.yx*.65-vec2(.00504*TIME,0.));
	float gate=1.-smoothstep(.007,.124,abs(.66*a+.34*b-.553));
	gate*=.39+.61*exp(-.012*dot(spot,spot));
	vec3 sun=vec3(0.);
	vec2 rock=(local.xz+local.y*vec2(.62,.33));
	float grain=n(rock*1.34);
	float broad=n(rock*.26);
	if(kind==0){
		vec3 slope=mat3(INV_VIEW_MATRIX)*NORMAL;
		vec2 plane=wall==1?(abs(slope.z)>abs(slope.x)?local.zy:local.xy):local.xz;
		vec2 bed_uv=local.xz/vec2(33.98,21.98)+.5;
		vec2 mm=plane*105.;
		vec2 warp=wash_shift(mm,vec2(slope.z,-slope.x));
		int mineral=shoreline(coats,vec2(85.,55.),bed_uv*vec2(85.,55.)-.5,warp,0);
		if(wall==1){
			vec2 site=clamp(bed_uv+.002*warp,vec2(.0001),vec2(.9999));
			float depth=max(.001,raise_bed(site));
			float count_here=round(texture(coats,vec2(site.x,site.y/19.)).g*255.);
			float row=ceil(count_here*clamp((local.y-.27+.02*warp.x)/depth,0.,1.));
			mineral=row<.5?0:int(texture(coats,vec2(site.x,(site.y+row)/19.)).r*255.+.5)-1;
			mineral=clamp(mineral,0,5);
		}
		vec4 grains=sediment(mm,mineral,minerals[mineral].rgb,rough);
		NORMAL=grain_normal(VERTEX,NORMAL,grains.a/105.);
		up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
		dye=grains.rgb*vec3(1.02,1.04,.97)*(.78+.32*broad+.14*grain);
		if(mineral==4) dye*=.83;
		float shadow=1.;
		for(int i=0;i<count;i++){
			vec2 d=(local.xz-bases[i].xy)/bases[i].z;
			float base=bases[i].z<0.?1.:0.;
			shadow=min(shadow,smoothstep(.13+.47*base,1.76+.61*base,dot(d,d)));
		}
		float contact=texture(contact_map,local.xz/vec2(34.,22.)+.5).r;
		if(mineral>=3) contact*=.43;
		dye*=(.16+.84*shadow)*(.73-.48*contact);
		if(wall==1) dye=mix(dye,vec3(.25,.173,.106),.37)*.72;
	}else if(kind==1){
		if(shingle){
			dye*=.68+.39*broad+.32*grain;
			if(bed_kind>0) dye=mix(dye,minerals[bed_kind].rgb*(.53+.58*broad),(bed_kind==3 || bed_kind==5?.88:.49)*(1.-.83*shard));
			if(shard>.5){
				NORMAL=fracture_face(VERTEX,NORMAL,1);
				up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
				dye*=.43+.68*grain+.54*up;
			}
		}else{
			vec4 skin=stone_skin(local*.19,0,dye,rough);
			dye=skin.rgb;
			NORMAL=stone_normal(VERTEX,NORMAL,.072*skin.w);
		}
	}else if(kind==4){
		float scale=quarry<0.?.39:.224;
		int id=quarry<0.?8:int(quarry);
		vec4 skin=stone_skin(local*scale+vec3(UV2.y,UV2.y*.71,UV2.y*.31),id,dye,rough);
		float relief_strength=.026*length(MODEL_MATRIX[0].xyz)/scale;
		NORMAL=stone_normal(VERTEX,fracture_face(VERTEX,NORMAL,id),relief_strength*skin.w);
		up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
		dye=skin.rgb;
		float patina=smoothstep(.59,.78,.36*broad+.27*grain+.37*up);
		dye=mix(dye,vec3(.071,.159,.018)*(.37+grain),patina*(quarry<0.?.56:.24));
		dye*=mix(.4,1.,smoothstep(-.13,.93,local.y));
		float sheen=.18*pow(max(0.,dot(reflect(-VIEW,NORMAL),mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32)))),24.);
		sun=vec3(.77,.92,1.)*(sheen+.066*rim)*max(0.,1.-rough)*(.31+gate);
	}else if(kind==2){
		// The sweep transports U around each trunk. Use integer repeats at
		// the UV seam, with narrow fibres carried by longer eroded ridges.
		vec2 log_uv=vec2(UV.x,UV.y+.27*UV2.y);
		float warp=n(log_uv*vec2(1.,.37));
		log_uv.x+=.022*(warp-.5)+.004*(n(log_uv*vec2(3.,1.6))-.5);
		float flute=n(log_uv*vec2(2.,.43));
		float cleft=n(log_uv*vec2(5.,.89));
		float split=1.-smoothstep(.004,.048+.32*fwidth(cleft),abs(cleft-.48));
		float fibre=n(log_uv*vec2(17.,2.2));
		float lint=n(log_uv*vec2(41.,6.1));
		float pore=n(log_uv*vec2(74.,14.));
		float fissure=split*smoothstep(.38,.68,flute+.17*grain);
		float wear=smoothstep(.44,.73,.52*flute+.24*fibre+.24*warp);
		float relief=.59*flute+.21*cleft+.23*fibre+.14*lint+.09*pore-.32*fissure;
		float face=step(.5,UV2.x);
		vec2 end_uv=vec2(UV.x,UV.y+.29*UV.x);
		float tear=n(end_uv*vec2(.72,4.1)+.043*grain);
		float chip=n(end_uv*vec2(2.1,6.7));
		float endcut=.19+.33*tear+.27*chip+.16*grain+.18*broad;
		endcut*=.35+.65*smoothstep(.14,.48,tear+.13*chip);
		relief=mix(relief,endcut,face);
		// Screen derivatives give geometric grain relief without relying
		// on a tangent at the seam, or on a tangent for the broken heart.
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
		float det=dot(dx,rx);
		vec3 slope=sign(det)*(dFdx(relief)*rx+dFdy(relief)*ry)/max(1e-8,abs(det));
		NORMAL=normalize(NORMAL-.079*slope/(1.+.076*length(slope)));
		up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
		float soaked=clamp(wood_age+.14*(.5-broad)*wood_age*(1.-wood_age),0.,1.);
		vec3 heart=mix(vec3(.97,.93,.86),vec3(.41,.35,.36),soaked);
		float ribbon=sin(log_uv.x*169.+7.*flute+2.2*fibre+5.*warp);
		float fine=1.-smoothstep(.002,.024,fwidth(log_uv.x));
		float deep=(1.-smoothstep(.012,.125,abs(ribbon)))*smoothstep(.29,.61,cleft)*fine;
		float eroded=smoothstep(.49,.69,flute+.24*(fibre-.47)+.09*lint)*fine;
		float open_grain=pow(max(.025,relief),2.1);
		dye*=1.-.73*deep;
		dye*=heart*(.18+1.63*open_grain+wear*.41)*(.65+.64*grain);
		dye+=vec3(.067,.039,.021)*wear*open_grain*(1.-.37*soaked);
		dye+=vec3(.053,.031,.017)*eroded*smoothstep(.31,.79,lint)*(.32+.91*wear);
		dye*=.87+.31*lint;
		dye+=vec3(.024,.015,.008)*face*endcut;
		// Tapered fissures with a worn, lighter lip on just one edge.
		float band=log_uv.x*19.+.14*fibre+.09*grain+.35*warp;
		float seam=fract(band)-.5;
		float width_aa=clamp(fwidth(band)*.62,.005,.13);
		float gap=smoothstep(.29,.72,flute+.26*cleft-.14*grain);
		float trench=1.-smoothstep(.022*gap,.049*gap+width_aa,abs(seam));
		float lip=1.-smoothstep(.01,.035+width_aa,abs(seam-.065));
		float visibility=gap*(1.-face)*fine;
		dye*=1.-.91*trench*visibility;
		dye+=vec3(.062,.034,.015)*lip*visibility*(.3+lint);
		dye+=vec3(.028,.017,.011)*smoothstep(.59,.74,pore)*fine*(.24+wear);
		dye*=mix(1.,.47+.81*chip,face);
		float patina=smoothstep(.55,.77,.53*broad+.28*grain+.2*up);
		dye=mix(dye,vec3(.034,.068,.012)*(.27+grain),patina*soaked*.75);
		float mat=smoothstep(.22,.61,COLOR.a+.48*(broad-.56)+.37*(grain-.5))*(1.-face);
		vec3 moss=mix(vec3(.015,.036,.004),vec3(.16,.264,.021),smoothstep(.29,.83,.58*grain+.47*pore));
		dye=mix(dye,moss,mat*.93);
		sun=dye*.32+vec3(.09,.071,.047)*(.19+.81*gate)*(.07+.76*rim)*(.12+up)*open_grain;
		rough=.72-.16*wear-.098*soaked;
	}else if(kind==3){
		float mid=abs(UV.x-.5)*2.;
		float strap=1.-step(.5,abs(floor(UV2.y)-3.));
		float rib=mix(45.*UV.y-8.*mid-3.*mid*mid+sin(5.*UV.y),mid*28.+.62*sin(UV.y*5.),strap);
		float veins=pow(.5+.5*cos(rib),8.)*(1.-smoothstep(.59,3.,fwidth(rib)));
		float edge=smoothstep(.77,1.,mid)*smoothstep(.07,.91,UV.y);
		float core=exp(-22.*mid)*(1.-smoothstep(.05,.44,fwidth(mid)));
		float young=fract(UV2.y)*.26+UV.y*.74;
		vec2 lamina=vec2(mid,UV.y)+fract(UV2.y)*2.;
		float cell=n(lamina*vec2(1.1,2.1));
		float fade=smoothstep(.68,.91,cell)*smoothstep(.46,.83,mid);
		dye*=vec3(.71,.89,.92)*(.82+.29*cell-.4*fade);
		float forks=pow(.5+.5*cos(rib*2.+4.*cell+5.*mid),11.)*(1.-smoothstep(.38,1.4,fwidth(rib)));
		float ribbed=core+.43*veins+.23*forks;
		dye+=vec3(.037,.057,.009)*ribbed*young;
		vec3 lx=dFdx(VERTEX),ly=dFdy(VERTEX);
		vec3 lrx=cross(ly,NORMAL),lry=cross(NORMAL,lx);
		float area=dot(lx,lrx);
		vec3 grad=sign(area)*(dFdx(ribbed)*lrx+dFdy(ribbed)*lry)/max(1e-8,abs(area));
		NORMAL=normalize(NORMAL-.014*grad/(1.+.043*length(grad)));
		dye*=vec3(.96,1.25,.94)*(.47+.51*young+.26*grain+.14*veins+.41*core);
		dye+=vec3(.018,.022,.003)*edge;
		float back=max(0.,dot(-NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
		sun=(vec3(.23,.31,.063)*edge+vec3(.16,.24,.02)*rim+dye*back*.84)*(.19+.89*gate)*(.28+.72*young);
		rough=.52;
	}
	float pool=.47+.38*n(q*.42)+.46*gate+lines*(.24+.77*up)*(.53+.79*gate);
	float shade=.41+.59*smoothstep(1.2,5.25,p.y);
	float canopy=n(spot*.069+vec2(.001,-.003)*TIME);
	shade*=.59+.48*smoothstep(.26,.63,canopy)+.19*gate;
	if(kind==0) shade=.53+.27*gate;
	ALBEDO=dye*.31;
	EMISSION=(dye*pool*(.31+up*1.21)+sun)*light_dye*shade;
	ROUGHNESS=rough;
	SPECULAR=kind==2?.112:.21;
}
