shader_type canvas_item;
#include "res://alluvium.gdshaderinc"
uniform int kind;
uniform vec4 tint;
void fragment(){
	vec2 coords=(UV-.5)*vec2(106.,68.);
	float matte;
	vec4 v=sediment(coords*.24,kind,tint.rgb,matte);
	vec3 n=grain_normal(vec3(coords*.24,0.),vec3(0.,0.,1.),v.w);
	float light=.34+max(dot(n,normalize(vec3(-.67,-.83,.84))),0.);
	vec2 edge=abs(coords)-vec2(44.,25.);
	float a=1.-smoothstep(7.9,9.,length(max(edge,vec2(.0))));
	COLOR=vec4(pow(v.rgb*light,vec3(.4545)),a);
}
