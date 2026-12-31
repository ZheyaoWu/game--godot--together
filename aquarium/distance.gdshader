shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float metre = 6.8;
varying vec3 normal_world;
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

varying vec3 land;
void vertex(){
	land=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz/metre;
	if(COLOR.g>COLOR.r && COLOR.g>COLOR.b){
		VERTEX+=NORMAL*(grain(land.xz*.74)-.5)*.093;
	}
	normal_world=normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	float range_m=length(VERTEX)/metre;
	float sun=max(0.,dot(normalize(normal_world),normalize(vec3(.51,.73,.55))));
	vec3 rock=COLOR.rgb*(.43+sun*.82+normal_world.y*.12);
	vec2 q=land.xz+land.y*vec2(.32,.47);
	float cracks=grain(land.xy*vec2(.53,1.64)+land.z*.77);
	float brush=grain(q*1.38);
	float high=grain(q*3.41);
	if(COLOR.g>COLOR.r && COLOR.g>COLOR.b){
		rock*=.19+.74*brush+.47*high+.32*cracks;
	}else if(COLOR.r<.41){
		rock*=.38+.57*cracks+.35*brush;
	}
	vec3 lit=rock*mix(vec3(.08,.13,.25),vec3(1.),day);
	lit*=mix(vec3(1.),vec3(1.32,.76,.48),gold);
	vec3 haze=mix(vec3(.037,.069,.145),vec3(.39,.55,.72),day);
	haze=mix(haze,vec3(.88,.48,.25),gold);
	float air=1.-exp(-pow(range_m*(.0027+rain*.003),1.67));
	ALBEDO=mix(lit,haze,air)*(1.-.38*rain);
}
