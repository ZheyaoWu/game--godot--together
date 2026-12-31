shader_type spatial;
uniform vec4 dye:source_color;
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
	vec2 p=UV*147.;
	float aa=1.-smoothstep(.7,4.,length(fwidth(p)));
	float nap=grain(UV*17.)-.5;
	float yarn=sin(p.x)*sin(p.y)+.33*sin(p.x*2.1+1.7*p.y);
	float t=abs(COLOR.r*2.-1.);
	float hem=t-.78;
	float blur=max(.012,fwidth(t));
	float thread=1.-smoothstep(.0,.019+blur,abs(hem));
	float edge=1.-smoothstep(.014,.064+blur,abs(hem));
	float folds=(COLOR.b-.5)*.15;
	float floss=.84+.103*COLOR.g+folds+.10*nap+.088*aa*yarn;
	ALBEDO=dye.rgb*floss*(.735+.265*smoothstep(-.58,.38,local.y))*(1.-.52*edge+.35*thread);
	ROUGHNESS=.91;
	SPECULAR=.19;
	RIM=.039;
	RIM_TINT=.74;
}
