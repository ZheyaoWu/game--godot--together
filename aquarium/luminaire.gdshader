shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
	float edge=pow(1.-abs(dot(n,VIEW)),3.);
	float window=smoothstep(.51,.87,-r.z)*(1.-smoothstep(.19,.48,abs(r.y)));
	float slat=pow(abs(sin(r.x*12.)),.35);
	float strip=exp(-13.*abs(r.y-.55))+.4*exp(-24.*abs(r.y+.34));
	vec3 warm=vec3(1.,.72,.42);
	if(UV.x>1.5){
		ALBEDO=vec3(.39,.27,.15);
		ROUGHNESS=.29;
		EMISSION=warm*(.045+1.21*UV.y*UV.y)*(.96-.42*edge)+vec3(.34,.38,.43)*window*slat;
	}else{
		vec3 finish=UV.x<.5?vec3(.26,.132,.067):vec3(.036,.031,.026);
		ALBEDO=finish;
		ROUGHNESS=.255;
		METALLIC=.71;
		EMISSION=finish*(.052+strip*1.54+.34*edge+window*slat*2.02);
	}
}
