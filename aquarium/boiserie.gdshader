shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint:source_color;
uniform float radius;
uniform float spring;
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
	vec2 q=UV;
	float board=floor(q.x/.96);
	float x=q.x+grain(q*vec2(1.8,.23))*.14+rand2(vec2(board,1.));
	float signal=grain(vec2(x*18.,q.y*.64))-.5;
	float fine=grain(vec2(x*76.,q.y*1.9))-.5;
	float seam=abs(fract(q.x/.96)-.5);
	float d=radius-length(vec2(q.x,max(0.,q.y-spring)));
	float border=min(d,q.y>.1?q.y-.18:min(-.93-q.y,q.y+4.48));
	float groove=1.-.18*(1.-smoothstep(.002,.013,seam))*smoothstep(.58,.6,border);
	float shadow=1.-.23*exp(-12.*abs(border-.58));
	ALBEDO=paint*COLOR.rgb*groove*shadow*(.93+.12*signal+.065*fine);
	float flute=q.x*21.;
	float taper=smoothstep(.47,.68,border)*(1.-smoothstep(-1.,-.4,q.y));
	float scallop=pow(.5+.5*cos(flute),3.)*taper;
	ALBEDO*=1.-.17*scallop;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(0.,0.,.27*sin(flute)*taper+.012*fine));
	ROUGHNESS=.49+.094*signal+.09*scallop;
	SPECULAR=.29;
	EMISSION=paint*COLOR.rgb*vec3(1.,.64,.37)*(.021+.18*exp(-.57*abs(q.y-spring-radius))+.11*exp(-1.6*abs(q.y+.61)));
}
