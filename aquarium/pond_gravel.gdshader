shader_type spatial;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float hash2(vec2 v){
	vec3 q=fract(v.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float sand_noise(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
void fragment(){
	float bed=sand_noise(p*1.65);
	float silt=sand_noise(p*8.+bed);
	float grit=sand_noise(p*173.);
	float shore=smoothstep(.54,.94,UV.x+.08*(bed-.5));
	float t=TIME*.48;
	vec2 q=p*8.;
	float wave=sin(q.x+sin(q.y*.73+t))+cos(1.14*q.y+sin(q.x*.91-t));
	float light=1.-smoothstep(.02,.26,abs(wave+.21*sin(2.*q.x+t)));
	vec3 sand=mix(vec3(.017,.068,.064),vec3(.087,.153,.118),.47*bed+.28*silt+.22*grit);
	ALBEDO=sand*(.86+.18*grit+.21*shore+(.13+.18*shore)*light);
	ROUGHNESS=.94;
	SPECULAR=.08;
}
