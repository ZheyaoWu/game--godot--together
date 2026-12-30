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
		VERTEX.xz*=1.+.44*foot+.026*sin(VERTEX.y*26.+data.x*7.);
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
void fragment(){
	vec3 n=normalize(normal);
	float sun=clamp(dot(n,vec3(.53,.76,-.32))*.5+.5,0.,1.);
	float dap=sin(pt.x*2.1+sin(pt.z*2.4+TIME*.33)*2.)+sin(pt.y*2.58+pt.z*1.7);
	dap+=.63*sin(dot(pt,vec3(3.1,4.7,2.8))+TIME*.35)+.51*cos(pt.z*5.78-pt.x*6.32);
	float light=smoothstep(.25,1.32,dap+sun*.7);
	vec3 c=mix(vec3(.062,.027,.018),vec3(.225,.098,.052),data.x);
	float bark=dot(stem.xz,vec2(78.,43.))+sin(12.*stem.y+stem.x*26.)*1.65;
	bark+=.85*cos(31.*stem.y+5.*stem.x)+.44*sin(68.*stem.y+20.*stem.z);
	float groove=sin(bark)+.45*sin(bark*2.71+stem.y*16.);
	float fissure=sin(bark*2.85+sin(stem.y*13.+stem.x*28.)*2.7);
	c*=.85+.16*groove-.31*smoothstep(.89,1.4,groove)+.083*fissure;
	float moss=smoothstep(.58,1.38,groove+.48*dap+fissure*.32)*(1.-smoothstep(2.,6.,pt.y+5.8));
	c=mix(c,vec3(.063,.116,.023),moss*.66);
	if(data.y>.5){
		c=mix(vec3(.008,.067,.056),vec3(.255,.51,.064),data.x*data.x);
		float tuft=sin(pt.x*13.7+sin(pt.z*9.))+sin(13.*pt.y+pt.z*11.);
		c*=.82+.25*smoothstep(.1,1.,tuft);
		if(data.w>.5) c*=.51+.7*smoothstep(.0,.64,length(stem));
	}
	if(data.z>.5) c=mix(vec3(.51,.61,.085),vec3(.96,.44,.045),data.x);

	c*=.32+.67*sun+.36*light;
	c+=vec3(.47,.48,.21)*light*sun*.16;
	c*=mix(vec3(.085,.15,.37),vec3(1.,.97,.78),day);
	c+=gold*vec3(.24,.09,.016)*sun;
	if(data.z>.2 && data.z<.5){
		c=vec3(.98,.81,.16)*(.62+.36*sin(TIME*2.+data.x*37.));
	}
	float f=smoothstep(10.,66.,length(VERTEX));
	vec3 mist=mix(vec3(.041,.094,.19),vec3(.37,.64,.59),day);
	c=mix(c,mist,f*(data.z>.2 ? .39 : .83)+rain*.12);
	float gap=pt.x+pt.y*.56+.18*sin(.77*TIME+pt.z);
	float shafts=pow(max(0.,sin(.97*gap+sin(gap*.47))),6.);
	shafts*=.59+.41*cos(gap*5.32);
	c+=vec3(.21,.183,.10)*shafts*day*(1.-rain)*smoothstep(10.,30.,length(VERTEX));
	ALBEDO=c*(1.-.32*quiet);
}
