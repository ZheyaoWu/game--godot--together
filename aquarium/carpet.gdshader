shader_type spatial;
render_mode cull_disabled;
uniform float progress=0.0;
uniform float ceiling=10.;
uniform float floor_level=-10.;
uniform float cut=0.;
varying vec3 point;
void vertex(){
	float age=smoothstep(INSTANCE_CUSTOM.r-.18,INSTANCE_CUSTOM.r+.12,mix(progress,1.,cut));
	float height=mix(1.,.48+.52*progress,cut);
	VERTEX*=age*vec3(1.,height,1.);
	vec3 axis=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y);
	float rise=dot(axis,VERTEX);
	float y=MODEL_MATRIX[3].y;
	VERTEX+=axis*(clamp(y+rise,floor_level,ceiling)-y-rise)/max(.00001,dot(axis,axis));
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	COLOR.rgb*=INSTANCE_CUSTOM.g*mix(vec3(1.13,1.2,.81),vec3(1.),age);
}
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
	vec2 uv=point.xz+point.y*vec2(.31,.17);
	float sunlight=grain(uv*2.25+vec2(TIME*.068,-TIME*.027));
	float moss=grain(uv*17.);
	ALBEDO=COLOR.rgb*(.54+.39*moss+.46*sunlight);
	BACKLIGHT=ALBEDO*.32;
	ROUGHNESS=.94;
	SPECULAR=.06;
}
