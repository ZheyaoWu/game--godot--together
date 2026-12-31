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
		VERTEX=sign(VERTEX)*pow(abs(VERTEX),vec3(.86,.78,.86));
		VERTEX*=1.+.089*sin(4.*VERTEX.z+s)*cos(3.6*VERTEX.x-s)+.053*sin(VERTEX.y*6.+s);
		VERTEX.x+=.09*VERTEX.y*VERTEX.y;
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
		vec2 v=pos.xz+pos.y*vec2(.41,1.73);
		float fracture=fb(v*2.8)+.48*fb(v*9.)+.27*fb(v*35.);
		float crystal=fb(v*103.)-.5;
		float vein=sin(13.*pos.y+pos.x*3.+warp*.46+fracture*2.6);
		float close=1.-smoothstep(.008,.071,length(fwidth(v)));
		vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL=normalize(mix(NORMAL,face,.38)+vec3(crystal,.5-fb(v*66.),0.)*.28*close);
		c*=.62+.43*fracture+.31*crystal*close;
		float light=pow(abs(vein),19.);
		float moss=smoothstep(.47,.94,axis.y+warp*.13+.77*(fracture-1.12))*smoothstep(-.19,.24,pos.y);
		c=mix(c*(.86+.092*warp+.062*grain)+.065*light,vec3(.082,.137,.037)*(.83+.24*grain),moss*.76);
		c*=.74+.26*smoothstep(-.61,.45,axis.y);
	}else if(surface==1){
		float bark=sin(163.*UV.x+1.3*warp+.44*grain);
		c*=.62+.12*bark+.08*grain+.39*fb(vec2(UV.x*85.,pos.y*2.3));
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
