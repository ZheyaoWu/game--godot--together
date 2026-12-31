shader_type spatial;
uniform int surface;
varying vec3 pos;
varying vec3 axis;
float seed2(vec2 v){
	vec3 a=fract(v.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float fb(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(seed2(i),seed2(i+vec2(1.,0.)),f.x),mix(seed2(i+vec2(0.,1.)),seed2(i+1.),f.x),f.y);
}
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	if(surface==0){
		float s=origin.x*1.7+origin.z;
		vec3 v=sign(VERTEX)*pow(abs(VERTEX),vec3(.74,.71,.78));
		// Intersect tilted joint planes before adding the eroded edges.
		vec3 a=normalize(vec3(.68,.38+.35*cos(s),.61));
		vec3 b=normalize(vec3(-.72,.58,.41*sin(s)));
		v-=a*max(0.,dot(v,a)-.77);
		v-=b*max(0.,dot(v,b)-.89);
		float bed=v.y+.17*v.z-.1*v.x;
		float fracture=fb(v.xz*3.+v.y*vec2(1.,2.)+s);
		float gap=1.-smoothstep(.0,.14,abs(fract(bed*2.2+s+.23*fracture)-.5));
		v.xz*=1.04+.18*(fracture-.6)-.068*gap;
		v.y+=.15*(fracture-.53)+.046*sin(6.*v.x+s);
		v.x+=.14*v.y*cos(s);
		VERTEX=v;
	}else if(surface==1){
		float fluting=sin(UV.x*TAU*5.+origin.y);
		VERTEX.xz*=1.+.054*fluting;
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if(surface==2){
		VERTEX.x+=.022*sin(TIME*1.46+pos.x+pos.z*1.79)*smoothstep(-1.,1.,VERTEX.y);
	}
}
void fragment(){
	vec3 c=pow(COLOR.rgb,vec3(1.72));
	float grain=sin(pos.x*25.+pos.y*38.)*cos(24.*pos.z+sin(pos.x*13.));
	float warp=sin(pos.x*6.+cos(2.*pos.z))+cos(4.*pos.y+pos.z*7.);
	float wet=1.-smoothstep(.01,.24,pos.y+.024*warp);
	if(surface==3){
		float beds=sin(8.*pos.y+warp*.43+grain*.1);
		float seam=smoothstep(.63,.94,beds);
		c*=.78+.082*warp+.064*grain+.19*axis.y-.098*seam;
	}else if(surface==0){
		vec2 v=pos.xz+pos.y*vec2(.41,1.73)+.163*fb(pos.zy*2.7);
		float fracture=fb(v*2.8)+.48*fb(v*9.)+.27*fb(v*35.);
		float crystal=fb(v*103.)-.5;
		float stratum=pos.y+.19*pos.x-.103*pos.z;
		float vein=sin(7.*stratum+.24*warp+fracture*1.42);
		float joint=abs(fract(fb(v*.97)*1.42+.19*fracture+.036*crystal)-.5);
		float split=1.-smoothstep(.012,.048,joint);
		float band=fb(vec2(pos.z+pos.x,stratum*18.+.58*fracture));
		float close=1.-smoothstep(.008,.071,length(fwidth(v)));
		vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL=normalize(mix(NORMAL,face,.54)+vec3(crystal,.5-fb(v*66.),0.)*.28*close);
		c*=.49+.36*fracture+.24*band+.44*crystal*close-.34*split;
		float light=pow(abs(vein),19.);
		float moss=smoothstep(.47,.94,axis.y+warp*.13+.77*(fracture-1.12))*smoothstep(-.19,.24,pos.y);
		c=mix(c*(.86+.092*warp+.062*grain)+.031*light,vec3(.082,.137,.037)*(.83+.24*grain),moss*.76);
		c*=.74+.26*smoothstep(-.61,.45,axis.y);
	}else if(surface==1){
		vec2 bark=vec2(122.*UV.x+.73*warp,pos.y*3.7);
		float plate=fb(bark*.43)+.44*fb(bark*1.75)+.2*fb(bark*4.1);
		float split=1.-smoothstep(.42,.76,plate);
		float lichen=smoothstep(.69,.88,fb(pos.xz*8.+pos.y*4.)+.1*plate);
		c*=.57+.31*plate-.37*split+.14*grain;
		c=mix(c,vec3(.192,.21,.103),lichen*.56);
		NORMAL=normalize(NORMAL+vec3(.23*(plate-.82),.11*grain,0.));
	}else{
		c*=.86+.17*axis.y+.12*warp+.06*grain;
		BACKLIGHT=.22*c;
	}
	if(pos.y<0.){
		vec2 q=pos.xz*5.+pos.y+sin(pos.zx*3.+TIME*.52);
		c+=vec3(.09,.17,.13)*pow(max(0.,1.-abs(sin(q.x+TIME)+cos(q.y-.69*TIME))),6.)*max(axis.y,0.);
	}
	ALBEDO=c*(1.-.24*wet);
	ROUGHNESS=mix(.88,.59,wet);
	SPECULAR=.24;
}
