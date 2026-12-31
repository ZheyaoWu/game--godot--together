shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float rain;
uniform float day;
uniform float gold;
uniform float quiet;
varying vec3 pt;
varying vec3 stem;
varying vec3 normal;
varying flat vec4 data;
void vertex(){
	data=INSTANCE_CUSTOM;
	// More rings on the primary trunks let roots flare and bends meet the side branches.
	if(data.w>.5 && data.y<.5){
		float foot=1.-smoothstep(-.5,-.39,VERTEX.y);
		float theta=atan(VERTEX.z,VERTEX.x);
		float ridge=sin(theta*7.+data.x+VERTEX.y*3.)+.55*sin(13.*theta-VERTEX.y*11.);
		VERTEX.xz*=1.+.44*foot+.033*sin(VERTEX.y*26.+data.x*7.)+ridge*(.034+.14*foot);
	}
	stem=VERTEX;
	pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float t=TIME+data.x*35.;
	if(data.z>.5){
		pt.y+=13.-mod(t*(.58+.29*data.x),19.);
		pt.x+=sin(t*1.5)+sin(t*.8);
		pt.z+=.49*cos(t);
	}else if(data.z>.2){
		pt.y+=.66*sin(t*.62)+.74;
		pt.x+=.32*cos(t*.74);
	}else{
		float sway=sin(pt.z*.67+TIME*.95)*max(0.,pt.y+6.)*.012;
		pt.x+=sway;
		float lift=clamp((pt.y+5.9)*.23,0.,1.);
		pt.x+=lift*.25*sin(pt.y*.43+pt.z*.41);
		pt.z+=lift*.18*cos(pt.y*.6+pt.x*.3);
		if(data.y>.5){
			pt.y+=.08*sin(t+pt.x)+.084*sin(4.*pt.x+pt.z*2.)*sin(pt.y*3.);
			pt.x+=.09*sin(t*.93+pt.z);
		}
	}
	if(data.z>.2){
		vec3 center=pt-(mat3(MODEL_MATRIX)*VERTEX);
		float size=1.;
		if(data.z<.5) size*=1.-.84*day;
		else size*=smoothstep(-5.7,-4.6,center.y)*(1.-smoothstep(11.,13.,center.y));
		if(quiet>.5){
			// Fade along sight lines through the display tank, before the rim.
			vec3 eye=CAMERA_POSITION_WORLD;
			vec3 ray=center-eye;
			vec3 inv=sign(ray)/max(abs(ray),vec3(.0001));
			vec3 a=(vec3(-4.24,0.,-1.56)-eye)*inv;
			vec3 b=(vec3(4.24,3.97,1.56)-eye)*inv;
			vec3 lo=min(a,b), hi=max(a,b);
			float gap=max(max(lo.x,lo.y),lo.z)-min(min(hi.x,hi.y),hi.z);
			size*=smoothstep(0.,.026,gap);
		}
		pt=center+(pt-center)*size;
	}
	VERTEX=(inverse(MODEL_MATRIX)*vec4(pt,1.)).xyz;
}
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

void fragment(){
	vec3 n=normalize(normal);
	float sun=clamp(dot(n,vec3(.53,.76,-.32))*.5+.5,0.,1.);
	float dap=sin(pt.x*2.1+sin(pt.z*2.4+TIME*.33)*2.)+sin(pt.y*2.58+pt.z*1.7);
	dap+=.63*sin(dot(pt,vec3(3.1,4.7,2.8))+TIME*.35)+.51*cos(pt.z*5.78-pt.x*6.32);
	vec2 plane=pt.xz+pt.y*vec2(.39,.81);
	float open=grain(plane*.51)*.65+grain(plane*2.7)*.35;
	float light=smoothstep(.48,.71,open+.056*dap);
	vec3 c=mix(vec3(.031,.023,.018),vec3(.135,.094,.061),data.x);
	if(data.y>.5){
		c=mix(vec3(.008,.03,.016),vec3(.176,.273,.066),data.x*data.x);
		float tuft=grain(pt.xz*2.+pt.y*vec2(.68,.23));
		c*=COLOR.rgb*(.52+.63*tuft);
		if(UV.y>0.){
			float rib=(1.-smoothstep(.013,.078,abs(UV.x)))*step(.001,UV.y);
			float thin=smoothstep(.41,.87,abs(UV.x));
			float visible=1.-smoothstep(.042,.46,fwidth(UV.x));
			c*=.42+.89*smoothstep(.0,.64,length(stem));
			c*=1.+visible*(.55*rib+.38*thin+.15*grain(UV*vec2(9.,17.)));
			c+=vec3(.051,.068,.013)*(.22+.86*light)*max(0.,-n.z)*day;
		}
	}else if(data.z<.2){
		vec2 bark=vec2(dot(stem.xz,vec2(48.,31.)),pt.y*.93);
		float bend=grain(bark*vec2(.39,1.2))+grain(bark*.92)*.38;
		bark.x+=3.*bend+.17*sin(pt.y*3.6);
		float gap=abs(grain(bark)-.51);
		float hair=grain(bark*vec2(4.2,3.4));
		float scab=grain(vec2(bark.x*1.46,pt.y*7.)*.96);
		float cut=1.-smoothstep(.006,.095,gap+.061*hair);
		float lip=smoothstep(.06,.11,gap)*(1.-smoothstep(.12,.19,gap));
		float worn=grain(vec2(73.*(stem.x-stem.z),pt.y*14.7)+bend*8.);
		c*=max(.06,.045+.55*scab+.41*hair+.31*bend-.41*cut+.18*lip+.55*worn);
		float moss=smoothstep(.52,.82,scab*.23+grain(pt.xy*1.16+pt.z)*.65+.22*hair);
		c=mix(c,vec3(.06,.10,.021)*(.43+hair),moss*(1.-smoothstep(1.,12.,pt.y+6.))*.71);
		c+=vec3(.085,.098,.067)*smoothstep(.83,.945,.54*hair+.46*scab);
	}
	if(data.z>.5) c=mix(vec3(.51,.61,.085),vec3(.96,.44,.045),data.x);

	c*=.16+.47*sun+1.06*light;
	c+=vec3(.47,.48,.21)*light*sun*.04;
	c*=mix(vec3(.085,.15,.37),vec3(1.,.97,.78),day);
	c*=mix(vec3(1.),vec3(1.29,.79,.41),gold);
	if(data.z>.2 && data.z<.5){
		c=vec3(.98,.81,.16)*(.62+.36*sin(TIME*2.+data.x*37.));
	}
	// Air between the observer and the window is clear.
	float outside=max(0.,length(VERTEX)-max(0.,CAMERA_POSITION_WORLD.z+6.));
	float f=smoothstep(10.,66.,outside);
	vec3 mist=mix(vec3(.041,.094,.19),vec3(.186,.296,.311),day);
	c=mix(c,mist,f*(data.z>.2 ? .39 : .83)+rain*.12);
	float gap=pt.x+pt.y*.56+.18*sin(.77*TIME+pt.z);
	float shafts=pow(max(0.,sin(.97*gap+sin(gap*.47))),6.);
	shafts*=.59+.41*cos(gap*5.32);
	c+=vec3(.21,.183,.10)*shafts*.098*day*(1.-rain)*smoothstep(10.,30.,outside);
	ALBEDO=c*(1.-.32*quiet);
}
