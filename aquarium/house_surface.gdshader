shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
	local=VERTEX;
	if(abs(UV.x-5.)<.25){
		float bend=smoothstep(4.5,13.,local.y);
		VERTEX.x+=.076*bend*sin(TIME*1.04+local.z*.75);
		VERTEX.z+=.048*bend*sin(TIME*1.59+local.x*.56);
	}
}
float hash(vec2 a){
	vec3 r=fract(a.xyx*vec3(.1031,.1193,.1375));
	r+=dot(r.yzx,r+19.17);
	return fract((r.x+r.y)*r.z);
}
float noise2(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
// Mineral washes on silk. All three leaves use the same local ink coordinates.
vec3 landscape(vec2 uv,vec3 paper,float fibre){
	float sun=length(uv-vec2(4.88,13.59));
	vec3 sky=mix(paper,vec3(.74,.28,.084),1.-smoothstep(1.27,1.31,sun));
	vec3 deep=vec3(.016,.054,.056);
	float broken=noise2(uv*4.6)*.13+noise2(uv*1.65)*.21;
	for(int layer=0;layer<5;layer++){
		float i=float(layer);
		float x=uv.x+12.33*i;
		float fold=noise2(vec2(x*.33,1.4))+.28*noise2(vec2(x*1.06,.41));
		float ridge=9.16-1.28*i+2.72*sin(.36*x+1.6)*.57+fold*2.58+broken;
		float y=ridge-uv.y;
		float mist=smoothstep(.0,3.76,y);
		float stroke=noise2(vec2(x*3.3+.49*y,.3*uv.y));
		float density=(.28+i*.155)*(.88+.16*stroke-.57*mist);
		sky=mix(sky,mix(paper,deep,density),smoothstep(-.038,.038,y));
	}
	return sky*(.97+.07*noise2(uv*19.)+fibre*.068);
}
void fragment(){
	vec2 p=local.xz+local.y*vec2(.37,.81);
	float m=UV.x;
	float detail=1.-smoothstep(.006,.043,length(fwidth(p)));
	vec3 dye=COLOR.rgb;
	float rough=.56;
	float metal=0.;
	vec3 glow=vec3(0.);
	float mottling=noise2(p*3.)-.5;
	if(m<.5){
		// Quarter-sawn veneer
		float t=p.y+.23*noise2(p*.56);
		vec2 grain_uv=vec2(p.x*.68,t*13.);
		float ribbon=noise2(grain_uv)+.16*noise2(grain_uv*3.71);
		float ring=t*63.+ribbon*4.1+1.97*noise2(p*1.38);
		dye*=.79+.39*ribbon+detail*(.084*sin(ring)+.094*noise2(p*97.));
		rough=.48+.17*ribbon;
	}else if(m<1.5){
		float nap=noise2(p*136.)-.5;
		float tuft=noise2(p*vec2(9.,15.));
		float fold=noise2(p*.78+vec2(local.z,.0));
		dye*=.865+.171*fold+.092*tuft*detail;
		float warp=sin(269.*p.x+nap*4.);
		float weft=sin(189.*p.y+warp);
		dye*=1.+.131*mottling+detail*(nap*.42+.082*warp*weft);
		NORMAL=normalize(NORMAL+vec3(warp,weft,.0)*.085*detail);
		float crease=sin(p.x*7.1+mottling*3.+p.y*.36)*smoothstep(.43,.73,noise2(p*.61));
		dye*=1.+.04*crease;
		RIM=.19;
		RIM_TINT=.66;
		dye+=vec3(.063,.048,.036)*pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
		rough=.86;
	}else if(m<2.5){
		float trace=noise2(p*vec2(.33,.66)+.19*mottling)+.066*noise2(p*5.3);
		float seam=abs(trace-.52);
		dye*=.93+.22*mottling+.24*detail*(noise2(p*47.)-.5);
		float edge=min(.042,fwidth(trace));
		float calcite=(1.-smoothstep(.001,.009+edge,seam))*(1.-edge*16.);
		dye+=vec3(.11,.091,.069)*calcite+vec3(.021,.017,.014)*(1.-smoothstep(.006,.048,seam));
		rough=.38+.15*noise2(p*7.);
	}else if(m<3.5){
		rough=.28+.11*noise2(vec2(local.x+local.z,local.y*57.))*detail;metal=.73;
	}else if(m<4.5){
		glow=dye*1.62;
	}else if(m<5.5){
		float u=abs(UV.x-5.)/.18;
		float rib=abs(fract(UV.y*12.-u*.57)-.5);
		float veins=(1.-smoothstep(.021,.089,rib))*(1.-smoothstep(.014,.091,fwidth(UV.y)));
		if(UV.y>0.) dye*=.73+.19*veins+.25*UV.y+.16*(1.-u);
		float sun=.5+.5*sin(local.y*2.17+local.x+local.z*1.72);
		dye*=.86+.31*mottling+.19*sun;
		glow=dye*(.074+.083*sun);
		BACKLIGHT=dye*.51;
		NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
		rough=.63;
	}else if(m<6.5){
		vec2 d=p-vec2(.85,.12);
		float r=length(d);
		float u=sin(15.*r+.35*sin(r*3.));
		float l=cos(17.*length(p+vec2(1.38,.31)));
		float ring=(u*.67+l*.33)*(1.-smoothstep(.3,3.2,r));
		dye+=vec3(.033,.052,.049)*pow(.5+.5*ring,3.);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*vec3(d.x,0.,d.y)*ring*.067);
		rough=.31;
	}else if(m>9.5){
		vec2 uv=local.xy;
		float thread=detail*sin(uv.y*135.)*cos(uv.x*141.);
		dye=landscape(uv,dye,thread);
		float cove=exp(-max(0.,16.45-uv.y)*.82);
		glow=dye*(.18+.99*cove)*vec3(1.,.84,.62);
		rough=.74;
	}else if(m>8.5){
		// Rift-cut oak on vertical fins, with softer distant highlights.
		float s=local.x+local.z*.78;
		float curl=noise2(vec2(s*1.6,local.y*.31));
		float band=noise2(vec2(s*16.+curl*1.64,local.y*.57));
		float pore=noise2(vec2(77.*s,local.y*7.1));
		float broad=noise2(vec2(s*2.72+curl,local.y*.126));
		dye*=.55+.34*band+.12*curl+.47*broad+detail*(pore-.5)*.31;
		rough=.44+.18*band;
	}else if(m>7.5){
		// Honed limestone. The bedding continues around both reveals.
		float u=local.x+local.z*.82;
		float y=local.y+.16*noise2(vec2(u*.43,local.y*.57));
		vec2 uv=vec2(u,y);
		float streak=noise2(uv*vec2(.83,8.1));
		float lime=noise2(uv*vec2(.3,1.27));
		float pore=smoothstep(.71,.96,noise2(uv*vec2(22.,37.))+.13*streak)*detail;
		dye*=.72+.23*lime+.12*streak+.14*mottling-.35*pore;
		dye*=mix(.65,1.,smoothstep(.7,2.6,local.y));
		rough=.71+.14*streak;
		NORMAL=normalize(NORMAL+vec3(mottling,pore-.06,0.)*.17*detail);
	}else{
		float t=TIME*1.19;
		float flame=noise2(vec2(local.x*3.,local.y-t))+.31*noise2(p*7.-t);
		glow=mix(vec3(1.,.14,.02),vec3(1.,.71,.29),flame)*smoothstep(.11,.86,flame)*1.8;
	}
	ALBEDO=dye; EMISSION=glow+dye*.038; ROUGHNESS=rough; METALLIC=metal; SPECULAR=.29;
}
