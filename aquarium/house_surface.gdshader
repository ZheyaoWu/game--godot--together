shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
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
		float ribbon=noise2(vec2(p.x*.8,t*12.));
		dye*=.83+.31*ribbon+detail*.09*sin(t*72.+ribbon*3.);
	}else if(m<1.5){
		float nap=noise2(p*136.)-.5;
		dye*=1.+.12*mottling+detail*(nap*.32+.047*sin(326.*p.x)*sin(171.*p.y));
		dye+=vec3(.063,.048,.036)*pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
		rough=.86;
	}else if(m<2.5){
		float seam=abs(noise2(p*.64+.24*mottling)-.52);
		dye*=.93+.22*mottling+.24*detail*(noise2(p*47.)-.5);
		dye+=vec3(.10,.075,.05)*(1.-smoothstep(.004,.055,seam));
		rough=.48;
	}else if(m<3.5){
		rough=.34;metal=.67;
	}else if(m<4.5){
		glow=dye*1.62;
	}else if(m<5.5){
		dye*=.91+.26*mottling;
		glow=dye*.092;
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
	}else{
		float t=TIME*1.19;
		float flame=noise2(vec2(local.x*3.,local.y-t))+.31*noise2(p*7.-t);
		glow=mix(vec3(1.,.14,.02),vec3(1.,.71,.29),flame)*smoothstep(.11,.86,flame)*1.8;
	}
	ALBEDO=dye; EMISSION=glow+dye*.038; ROUGHNESS=rough; METALLIC=metal; SPECULAR=.29;
}
