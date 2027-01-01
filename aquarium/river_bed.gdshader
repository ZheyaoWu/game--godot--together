shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform int kind=0;
uniform vec3 bases[40];
uniform int count;
uniform vec3 light_dye : source_color=vec3(.87,.97,1.);
uniform vec3 center;
varying vec3 p;
varying vec3 local;

void vertex(){
	local=VERTEX;
	if(kind==3){
		vec3 v=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-center;
		float phase=dot(v.xz,vec2(.33,.24))+.19*v.y;
		float flex=UV.y*UV.y*(.115+.31*smoothstep(3.,15.,local.y));
		VERTEX.z+=flex*(.53*sin(TIME*1.17+phase)+.18*cos(phase*2.7+TIME*.81));
		VERTEX.x+=flex*(sin(TIME*.87+phase)+.23*sin(TIME*1.84+phase*1.3));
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
	float gate=.5+.5*cos(.58*p.z+.18*p.y-.34*p.x+.56*sin(TIME*.37));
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
		float mid=abs(UV.x-.5);
		float rib=98.*UV.y-mid*11.+sin(6.*UV.y);
		float veins=pow(.5+.5*cos(rib),9.)*(1.-smoothstep(.84,3.1,fwidth(rib)));
		float edge=smoothstep(.365,.5,mid)*(.42+.58*UV.y);
		dye+=vec3(.08,.116,.01)*edge;
		dye*=vec3(1.24,1.47,1.05);
		sun=(vec3(.76,.89,.156)*edge+vec3(.24,.34,.052)*rim)*(.26+gate)*(.27+.73*UV.y);
		dye*=.57+.77*UV.y+.32*grain+.19*veins+.51*exp(-mid*32.);
		rough=.41;
	}
	float pool=.43+.42*n(q*.42)+.39*gate+lines*(.47+1.13*up);
	float shade=.52+.48*smoothstep(.9,3.72,p.y);
	if(kind==0) shade=.89;
	ALBEDO=dye*.31;
	EMISSION=(dye*pool*(.31+up*1.21)+sun)*light_dye*shade;
	ROUGHNESS=rough;
	SPECULAR=.21;
}
