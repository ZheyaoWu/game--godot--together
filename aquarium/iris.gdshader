shader_type spatial;
uniform int kind;
varying vec2 iris;
void vertex(){
	iris=VERTEX.xy*2.;
}
void fragment(){
	float a=atan(iris.y,iris.x+.00001);
	float spokes=sin(63.*a+sin(a*19.))*sin(32.*a);
	float top=smoothstep(-.03,.27,iris.y+.08*cos(a*6.));
	vec3 hue=vec3(.97,.72,.21);
	if(kind<=2) hue=kind==2 ? vec3(.03,.93,.47):vec3(.03,.81,1.);
	if(kind==3 || kind==4 || kind==7 || kind==8 || kind==10 || kind==13) hue=vec3(.92,.038,.006);
	if(kind==9) hue=vec3(.12,.84,.75);
	vec3 base=kind==12 ? vec3(.78,.43,.09):vec3(.44,.49,.41);
	ALBEDO=mix(base,hue,top)*(.73+.18*spokes);
	ALBEDO*=1.-.73*smoothstep(.9,1.,length(iris));
	ROUGHNESS=.3;
	SPECULAR=.31;
}
