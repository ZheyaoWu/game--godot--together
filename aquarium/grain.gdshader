shader_type spatial;
render_mode cull_disabled;
uniform bool timber;
uniform int species;
varying vec3 local_pos;
varying vec2 origin;
void vertex(){
	local_pos = VERTEX;
	origin=MODEL_MATRIX[3].xz;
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
	float stone=grain(p*13.)*.56+grain(p*39.)*.3+grain(p*147.)*.14;
	float cavity=smoothstep(0.0,.4,local_pos.y);
	float ridge;
	if(timber){
		float swirl=grain(vec2(UV.x*9.,UV.y*3.));
		float u=UV.x*71.+1.6*sin(UV.y*5.+UV.x*16.)+2.8*swirl+.42*stone;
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
			float vein=sin(9.*p.y+4.*p.x+.42*grain(p*5.)+.46*sin(3.*p.x)+origin.x*2.);
			ridge=.29+.23*stone+.14*grain(p*2.)+.097*smoothstep(.992,1.,vein)+.11*sin(origin.x*4.);
		}
	}
	float roughness_detail=grain(p*210.);
	ALBEDO=COLOR.rgb*(.36+ridge*1.05+.21*roughness_detail)*mix(.65,1.,cavity);
	AO=clamp(.29+.35*cavity+.43*ridge,0.,1.);
	AO_LIGHT_AFFECT=.55;
	if(timber) ALBEDO*=vec3(.68,.61,.55);
	SPECULAR=timber?.065:.115; ROUGHNESS=.84+.11*roughness_detail;
}
