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
		VERTEX.z+=.17*UV.y*UV.y*sin(TIME*1.31+VERTEX.x*1.63+VERTEX.y);
		VERTEX.x+=.091*UV.y*sin(TIME*.86+VERTEX.z*2.);
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-center;
}
float n(vec2 q){return texture(field,q).r;}
void fragment(){
	vec2 q=(p.xz+p.y*vec2(.17,.15))*.071;
	vec2 drift=vec2(.023,-.017)*TIME;
	float wave=n(q+drift)+n(q.yx*1.32-drift);
	float aa=min(.08,fwidth(wave));
	float lines=1.-smoothstep(.009,.064+aa,abs(wave-1.))+.53*(1.-smoothstep(.003,.034+aa,abs(wave-.84)));
	vec3 dye=COLOR.rgb;
	float rough=.72;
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
		float moss=smoothstep(.57,.72,.62*broad+.34*grain+.11*n(bark*2.));
		dye=mix(dye,vec3(.116,.293,.023)*(.42+grain),moss*.86);
	}else if(kind==3){
		float mid=abs(UV.x-.5);
		float rib=67.*UV.y-mid*6.;
		float veins=pow(.5+.5*cos(rib),9.)*(1.-smoothstep(.84,3.1,fwidth(rib)));
		float edge=smoothstep(.365,.5,mid)*(.42+.58*UV.y);
		dye+=vec3(.08,.116,.01)*edge;
		dye*=vec3(1.22,1.58,1.12);
		dye*=.57+.77*UV.y+.32*grain+.19*veins+.51*exp(-mid*32.);
		rough=.41;
	}
	float pool=.56+.45*n(q*.42)+.75*lines;

	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	float up=max(0.,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.27,.98,.32))));
	ALBEDO=dye*.43;
	EMISSION=dye*pool*light_dye*(.32+up*1.22)*(.66+.34*smoothstep(.6,2.91,p.y));
	ROUGHNESS=rough;
	SPECULAR=.21;
}
