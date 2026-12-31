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
	}else if(kind==3){
		vec2 stone=uv+cloud*.27+cut*.035;
		float grain=field(stone*4.6)+.59*field(stone*13.)+.26*field(stone*31.);
		float pores=smoothstep(.69,.92,field(uv*65.)+.14*cut)*detail;
		float bed=field(vec2(stone.x*1.33,stone.y*12.));
		ALBEDO*=.785+.19*grain+.156*cloud+.08*bed-.24*pores;
		ALBEDO+=vec3(.038,.026,.011)*smoothstep(1.02,1.29,grain);
		ROUGHNESS=.77+.116*cut+.09*pores;
		NORMAL=normalize(NORMAL+vec3(dust,cut,0.)*(.119+.25*pores)*detail);
	}else{
		float oak=field(vec2(uv.x*.44,uv.y*8.4+cloud*1.09+cut*.24));
		ALBEDO*=.91+.19*oak+.13*cut+.037*cloud;
		ROUGHNESS=.51+.112*oak;
	}
	NORMAL=normalize(NORMAL+vec3(dust,cut,0.)*detail*(kind==1?.14:.042));
}
