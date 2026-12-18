shader_type spatial;
render_mode cull_disabled;
uniform bool timber;
varying vec3 local_pos;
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
	float stone=grain(p*13.)*.56+grain(p*39.)*.3+grain(p*147.)*.14;
	float cavity=smoothstep(0.0,.4,local_pos.y);
	float ridge;
	if(timber){
		float u=UV.x*95.+.7*sin(UV.y*9.+UV.x*32.)+stone;
		ridge=grain(vec2(u,UV.y*4.))*.68+grain(vec2(u*2.3,UV.y*15.))*.32;
		ROUGHNESS=.68;
	}else{
		ridge=stone;
		float seam=abs(fract(p.y*5.1-p.x*2.6+stone*.56)-.5);
		ridge+=.24*(1.-smoothstep(.0,.035,seam));
		ROUGHNESS=.49+.18*stone;
	}
	float roughness_detail=grain(p*210.);
	ALBEDO=COLOR.rgb*(.36+ridge*1.05+.21*roughness_detail)*mix(.65,1.,cavity);
	AO=clamp(.29+.35*cavity+.43*ridge,0.,1.);
	AO_LIGHT_AFFECT=.55;
	SPECULAR=.38;
}
