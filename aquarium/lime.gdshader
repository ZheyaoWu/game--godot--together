shader_type spatial;
uniform vec3 wash:source_color;
uniform float height;
varying vec3 local;
void vertex(){local=VERTEX;}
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
	vec2 p=vec2(local.x+local.z,local.y);
	float d=abs(height-local.y);
	float foot=abs(height+local.y);
	float lime=.9+.064*grain(p*2.)+.045*grain(p*13.)+.046*grain(p*38.);
	float near_detail=1.-smoothstep(.015,.11,length(fwidth(p)));
	float plaster=grain(p*vec2(.65,1.51)+grain(p*.46)*.43);
	float pore=grain(p*vec2(41.,77.));
	lime*=.91+.143*plaster+.052*near_detail*(pore-.5);
	NORMAL=normalize(NORMAL+vec3(grain(p*8.)-.5,pore-.5,0.)*.13*near_detail);
	ALBEDO=wash*lime*mix(.47,1.,smoothstep(0.,1.4,foot));
	ROUGHNESS=.87;
	EMISSION=wash*vec3(1.,.64,.32)*(.39*exp(-.87*d)+.047*exp(-.18*d));
}
