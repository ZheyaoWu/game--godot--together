shader_type spatial;
render_mode cull_disabled;
uniform int mode;
instance uniform bool still=false;
varying vec3 local_pos;
void vertex(){
	if(mode==3 && !still){
		float t=mod(TIME+1.1,4.91);
		VERTEX.yz+=UV2*smoothstep(.0,.071,t)*(1.-smoothstep(.091,.206,t));
	}
	local_pos=VERTEX;
	VERTEX.y+=.011*(1.-smoothstep(1.421,1.552,VERTEX.y));
}
float disc(vec2 p,float r){return 1.-smoothstep(r-.035,r+.035,length(p));}
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 c=COLOR.rgb;
	float rim=1.-max(0.,dot(n,VIEW));
	SPECULAR=.025;
	ROUGHNESS=.81;
	if(mode==0 || mode==3){
		vec3 front=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(0.,0.,-1.));
		NORMAL=normalize(mix(n,front,mode==0?.29:.71));
		c*=mix(vec3(1.,.87,.83),vec3(1.),smoothstep(.0,.42,dot(n,VIEW)));
		if(mode==0) c*=(.95-.2*smoothstep(.69,.89,rim))*(1.-.32*smoothstep(1.574,1.616,local_pos.y));
		EMISSION=c*vec3(.185,.162,.153);
	}else if(mode==1){
		vec2 p=UV;
		float r=length(p);
		float a=atan(p.y,p.x+.00001);
		float band=1.-smoothstep(.39,.91,abs(r-.57));
		vec3 iris=mix(vec3(.04,.52,.49),vec3(.021,.035,.10),smoothstep(-.91,.39,p.y));
		iris*=.91+.085*cos(41.*a+sin(a*11.))*band;
		iris+=vec3(.13,.47,.34)*disc((p+vec2(0.,.07))*vec2(.95,1.),.81)*smoothstep(.23,.77,-p.y);
		iris=mix(vec3(.015,.012,.044),iris,smoothstep(.375,.46,length(p*vec2(1.17,.91))));
		iris=mix(iris,vec3(.019,.014,.048),smoothstep(.77,.93,r));
		c=mix(iris,vec3(.93,.875,.817),smoothstep(.96,1.025,r));
		c*=1.-.36*smoothstep(.14,.76,p.y);
		float shine=disc(p-vec2(-.38,.33),.169)+disc(p-vec2(.46,-.39),.083);
		EMISSION=c*.48+vec3(1.52,1.48,1.4)*shine;
	}else if(mode==2){
		float f=UV.x;
		float t=UV.y;
		float peak=local_pos.y+.004*sin(7.*f+t*3.)+.008*cos(local_pos.x*55.);
		float sheen=smoothstep(1.61,1.63,peak)*(1.-smoothstep(1.638,1.666,peak));
		float thread=.5+.5*sin(24.*f+sin(f*5.+t*9.));
		c*=.93+.19*thread-.45*smoothstep(.69,1.,min(1.,abs(f)));
		c*=.72+.28*smoothstep(.03,.26,t);
		c+=vec3(.082,.049,.044)*sheen*(.54+thread*.6);
		EMISSION=c*.19+vec3(.052,.035,.048)*smoothstep(.63,.93,rim);
	}else{EMISSION=c*.13;}
	ALBEDO=c;
}
void light(){
	float d=dot(NORMAL,LIGHT);
	float level=.23+.47*smoothstep(-.13,.10,d)+.3*max(0.,d);
	DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*level/PI;
}
