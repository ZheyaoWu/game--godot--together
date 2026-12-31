shader_type spatial;
uniform bool pale;
varying vec3 pos;
void vertex(){pos=VERTEX;}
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
	vec2 p=pos.xz+vec2(.55,.73)*pos.y;
	float g=grain(p*1.66);
	float h=grain(p*6.);
	float vein=p.x+.65*p.y+g*.54+.14*h+.045*grain(p*28.);
	float line=abs(fract(vein*.69)-.5);
	float ring=exp(-line*81.)+.51*exp(-43.*abs(line-.083));
	vec3 base=pale?vec3(.59,.466,.33):vec3(.039,.027,.024);
	ALBEDO=base*(.78+g*.52+h*.21)+(pale?-.15:.121)*ring;
	ROUGHNESS=.29+.067*h;
	SPECULAR=.43;
}
