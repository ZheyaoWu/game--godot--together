shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform int kind=0;
uniform vec3 bases[72];
uniform int count;
uniform vec3 light_dye : source_color=vec3(.87,.97,1.);
uniform vec3 center;
varying vec3 p;
varying vec3 local;

void vertex(){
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
		dye=vec3(.59,.48,.31)*(.56+.69*broad+.33*grain+.32*(n(p.xz*5.2)-.5));
		float shadow=1.;
		for(int i=0;i<count;i++){
			vec2 d=(local.xz-bases[i].xy)/bases[i].z;
			shadow=min(shadow,smoothstep(.13,1.76,dot(d,d)));
		}
		dye*=(.16+.84*shadow)*.79;
	}else if(kind==1){
		float seams=exp(-abs(broad+.09*grain-.66)*64.);
		dye*=.37+.68*broad+.51*grain+.38*seams;
		dye=mix(dye,vec3(.105,.24,.039)*(.52+grain),smoothstep(.45,.64,broad*.59+grain*.15+local.y*.14));
	}else if(kind==4){
		vec2 slate=vec2(local.x+.47*local.z,local.y-.45*local.x+.17*local.z);
		float slip=n(slate*vec2(.09,.63)+.06*broad);
		float seam=1.-smoothstep(.004,.041+fwidth(slip),abs(slip-.47));
		float mica=pow(smoothstep(.51,.79,grain),3.);
		dye*=.29+.85*slip+.36*grain+.62*mica;
		dye+=vec3(.11,.136,.119)*seam*grain;
		float patina=smoothstep(.46,.76,.38*broad+.49*grain+.26*up);
		dye=mix(dye,vec3(.065,.213,.018)*(.19+grain),patina);
		rough=.68;
	}else if(kind==2){
		vec2 bark=vec2(UV.x*3.2,UV.y*.57);
		float ridges=n(bark+vec2(.06*n(bark*2.4),0.));
		dye*=.17+1.42*ridges*ridges+.39*grain+.23*n(bark*6.);
		float flutes=sin(UV.x*119.+n(bark*1.65)*9.5+UV.y*6.);
		float pores=n(vec2(UV.x*9.,UV.y*1.1));
		float cut=pow(.5+.5*flutes,7.)*(1.-smoothstep(.002,.021,fwidth(UV.x)));
		dye*=vec3(1.31,1.14,.87)*(.57+pores+cut*.55);
		float moss=smoothstep(.54,.71,.48*broad+.37*grain+.21*up);
		sun=vec3(.93,.53,.09)*(.14+.86*gate)*(.13+cut*.34+1.28*rim)*(.12+up);
		rough=.52;
		dye=mix(dye,vec3(.116,.293,.023)*(.42+grain),moss*.86);
	}else if(kind==3){
		float mid=abs(UV.x-.5)*2.;
		float strap=1.-step(.5,abs(floor(UV2.y)-3.));
		float rib=mix(45.*UV.y-8.*mid-3.*mid*mid+sin(5.*UV.y),mid*28.+.62*sin(UV.y*5.),strap);
		float veins=pow(.5+.5*cos(rib),8.)*(1.-smoothstep(.59,3.,fwidth(rib)));
		float edge=smoothstep(.77,1.,mid)*smoothstep(.07,.91,UV.y);
		float core=exp(-22.*mid)*(1.-smoothstep(.05,.44,fwidth(mid)));
		float young=fract(UV2.y)*.26+UV.y*.74;
		dye*=vec3(.96,1.25,.94)*(.47+.51*young+.26*grain+.14*veins+.41*core);
		dye+=vec3(.041,.05,.008)*edge;
		float back=max(0.,dot(-NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
		sun=(vec3(.55,.65,.073)*edge+vec3(.16,.24,.02)*rim+dye*back*.84)*(.19+.89*gate)*(.28+.72*young);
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
	SPECULAR=.21;
}
