shader_type spatial;
render_mode cull_disabled;
uniform bool timber;
uniform int species;
varying vec3 local_pos;
uniform vec3 variation=vec3(0.);
uniform vec4 tint_shift=vec4(1.);
void vertex(){
	local_pos = VERTEX;
}
float hash(vec2 p){
	vec3 a = fract(p.xyx * vec3(.1031,.11369,.13787));
	a += dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float grain(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void fragment(){
	vec2 p=local_pos.xy+local_pos.z*vec2(-.61,.74);
	p+=variation.xy*11.;
	float stone=grain(p*13.)*.56+grain(p*39.)*.3+grain(p*147.)*.14;
	float cavity=smoothstep(0.0,.4,local_pos.y);
	float ridge;
	if(timber && species!=2 && species!=5 && species!=7){
		// A single warped volume across the stump, buttress and runners.
		vec3 q=local_pos+variation*4.;
		float knot=grain(p*3.8)+.32*grain(p*12.);
		float curl=knot*2.2+.31*stone+.6*sin(q.x*10.+q.y*5.);
		float up=smoothstep(.27,.84,UV.x);
		vec2 across=vec2(q.y*77.+curl+sin(q.x*7.),q.x*5.);
		vec2 upright=vec2(q.x*77.+curl+sin(q.y*7.),q.y*5.);
		vec2 depth=vec2(q.z*83.+curl,(q.x+q.y)*7.);
		float fibre=mix(grain(across),grain(upright),up);
		float lines=mix(grain(across*2.8),grain(upright*2.8),up);
		float split=mix(grain(across*.42),grain(upright*.42),up);
		float scar=smoothstep(.66,.85,split+.14*(fibre-.5));
		ridge=.59*fibre+.34*lines+.26*grain(depth)+.21*knot-.26-.47*scar;
		ridge=clamp(ridge,.025,1.15);
	}else if(timber){
		float swirl=grain(vec2(UV.x*9.+variation.x*22.,UV.y*3.+variation.z*12.));
		float u=UV.x*(48.+variation.y*41.)+1.6*sin(UV.y*5.+UV.x*16.)+2.8*swirl+.42*stone;
		ridge=grain(vec2(u,UV.y*4.))*.68+grain(vec2(u*2.3,UV.y*15.))*.32;
		if(species==2 || species==7) ridge=mix(ridge,.56,.39);
		if(species==5) ridge+=.17*sin(u*1.35+UV.y*5.);
		if(species==6) ridge*=.71+.46*grain(vec2(u*.22,UV.y*2.));
		float fissure=smoothstep(.66,.88,grain(vec2(u*.62,UV.y*2.7)));
		ridge=.21+.58*ridge+.17*swirl-.31*fissure;
		NORMAL=normalize(NORMAL+.055*(ridge-.45)*vec3(1.,.6,.9));
	}else{
		ridge=stone;
		float seam=abs(fract(p.y*5.1-p.x*2.6+stone*.56)-.5);
		ridge+=.24*(1.-smoothstep(.0,.035,seam));
		if(species==6 || species==7){
			vec2 cell=species==6?vec2(p.x*16.-p.y*6.,p.y*6.):p*35.;
			float pits=grain(cell);
			ridge*=.2+.87*smoothstep(.23,.44,pits);
			ridge+=.26*(1.-smoothstep(.0,.052,abs(pits-.43)));
		}
		if(species==0){
			float vein=sin((5.+variation.z*9.)*p.y+(variation.y-.5)*19.*p.x+.42*grain(p*5.)+.46*sin(3.*p.x));
			ridge=.29+.23*stone+.14*grain(p*2.)+(.035+.17*variation.x)*smoothstep(.968+.025*variation.y,1.,vein);
		}
	}
	float roughness_detail=grain(p*210.);
	ALBEDO=COLOR.rgb*tint_shift.rgb*(.36+ridge*1.05+.21*roughness_detail)*mix(.65,1.,cavity);
	AO=clamp(.29+.35*cavity+.43*ridge,0.,1.);
	AO_LIGHT_AFFECT=.55;
	if(timber) ALBEDO*=vec3(.68,.61,.55);
	SPECULAR=timber?.065:.115; ROUGHNESS=.84+.11*roughness_detail;
}
