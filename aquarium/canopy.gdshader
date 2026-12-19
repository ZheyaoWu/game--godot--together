shader_type spatial;
render_mode unshaded;
uniform float rain;
uniform float day;
uniform float gold;
uniform float quiet;
varying vec3 pt;
varying vec3 local;
varying vec3 normal;
varying flat vec4 data;
void vertex(){
	data=INSTANCE_CUSTOM;
	pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=pt;
	local.x-=MODEL_MATRIX[3].x;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float t=TIME+data.x*35.;
	if(data.z>.5){
		pt.y+=13.-mod(t*.94,19.);
		pt.x+=sin(t*1.5)+sin(t*.8);
		pt.z+=.49*cos(t);
	}else if(data.z>.2){
		pt.y+=.66*sin(t*.62)+.74;
		pt.x+=.32*cos(t*.74);
	}else{
		float sway=sin(pt.z*.67+TIME*.95)*max(0.,pt.y+6.)*.012;
		pt.x+=sway;
		if(data.y>.5){
			pt.y+=.08*sin(t+pt.x)+.19*sin(4.*pt.x+pt.z*2.)*sin(pt.y*3.);
			pt.x+=.09*sin(t*.93+pt.z);
		}
	}
	VERTEX=(inverse(MODEL_MATRIX)*vec4(pt,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(normal);
	float sun=clamp(dot(n,vec3(.53,.76,-.32))*.5+.5,0.,1.);
	float dap=sin(pt.x*2.1+sin(pt.z*2.4+TIME*.33)*2.)+sin(pt.y*2.58+pt.z*1.7);
	dap+=.63*sin(dot(pt,vec3(3.1,4.7,2.8))+TIME*.35)+.51*cos(pt.z*5.78-pt.x*6.32);
	float light=smoothstep(.25,1.32,dap+sun*.7);
	vec3 c=mix(vec3(.062,.027,.018),vec3(.29,.154,.075),data.x);
	c*=.88+.12*sin(43.*pt.x+pt.y+sin(pt.z*53.));
	if(data.y>.5){
		c=mix(vec3(.009,.085,.053),vec3(.29,.58,.062),data.x);
		float tuft=sin(pt.x*13.7+sin(pt.z*9.))+sin(13.*pt.y+pt.z*11.);
		c*=.82+.25*smoothstep(.1,1.,tuft);
	}
	if(data.z>.5) c=vec3(.94,.56,.049);
	if(pt.y< -5.76){
		float path=abs(local.x-3.*sin(pt.z*.18))+.21*sin(pt.x*7.+pt.z*2.);
		c=mix(vec3(.44,.26,.116),vec3(.07,.15,.025),smoothstep(.6,2.3,path));
		light*=.37;
	}
	c*=.23+.78*sun+.72*light;
	c+=vec3(.45,.53,.08)*light*sun*.37;
	c*=mix(vec3(.085,.15,.37),vec3(1.,.97,.78),day);
	c+=gold*vec3(.24,.09,.016)*sun;
	if(data.z>.2 && data.z<.5){
		c=vec3(.98,.81,.16)*(.62+.36*sin(TIME*2.+data.x*37.));
	}
	float f=smoothstep(12.,75.,length(VERTEX));
	vec3 mist=mix(vec3(.041,.094,.19),vec3(.45,.66,.48),day);
	c=mix(c,mist,f*.83+rain*.12);
	float gap=pt.x+pt.y*.56+.18*sin(.77*TIME+pt.z);
	float shafts=pow(max(0.,sin(.97*gap+sin(gap*.47))),6.);
	shafts*=.59+.41*cos(gap*5.32);
	c+=vec3(.21,.18,.063)*shafts*day*(1.-rain)*smoothstep(10.,30.,length(VERTEX));
	ALBEDO=c*(1.-.32*quiet);
}
