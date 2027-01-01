shader_type spatial;
uniform vec3 honey:source_color;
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
	vec2 q=vec2(local.x+local.y, local.z+.46*local.y);
	float knot=length((q-vec2(.8,.1))*vec2(.25,1.));
	float warp=q.y+.18*grain(q*vec2(.51,2.2))+.063*exp(-knot*4.);
	float core=grain(vec2(q.x*.59,warp*7.))-.5;
	float fiber=grain(vec2(q.x*4.7,warp*104.))-.5;
	float aa=1.-smoothstep(.006,.089,fwidth(warp));
	float growth=sin(warp*65.+core*3.7);
	float tone=.82+core*.34+aa*(fiber*.23+growth*.081)-.18*exp(-knot*8.);
	ALBEDO=honey*tone;
	ROUGHNESS=.55+.063*fiber*aa+.07*core;
	SPECULAR=.24;
}
