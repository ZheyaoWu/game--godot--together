shader_type spatial;
uniform int kind;
varying vec3 p;
varying vec3 plane;
#include "shore_noise.gdshaderinc"
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	plane=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	vec2 uv=vec2(p.z+p.x*plane.z,p.y+p.x*plane.y);
	float detail=1.-smoothstep(.012,.12,length(fwidth(uv)));
	float dust=field(uv*52.)-.5;
	float cloud=field(uv*.83)-.5;
	float cut=field(vec2(uv.x*3.4,uv.y*31.+cloud*3.))-.5;
	ALBEDO=COLOR.rgb;
	if(kind==0){
		METALLIC=.64;
		ROUGHNESS=.31+cut*.16;
		ALBEDO*=.92+.24*cut+.12*cloud;
	}else if(kind==1){
		ROUGHNESS=.89;
		ALBEDO*=.96+.088*cloud+.119*dust*detail;
	}else{
		float oak=field(vec2(uv.x*.44,uv.y*8.4+cloud*1.09+cut*.24));
		ALBEDO*=.91+.19*oak+.13*cut+.037*cloud;
		ROUGHNESS=.51+.112*oak;
	}
	NORMAL=normalize(NORMAL+vec3(dust,cut,0.)*detail*(kind==1?.14:.042));
}
