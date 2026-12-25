shader_type spatial;
render_mode cull_disabled;
uniform float progress=0.0;
uniform float ceiling=10.;
uniform float floor_level=-10.;
uniform float cut=0.;
void vertex(){
	float age=smoothstep(INSTANCE_CUSTOM.r-.18,INSTANCE_CUSTOM.r+.12,mix(progress,1.,cut));
	float height=mix(1.,.48+.52*progress,cut);
	VERTEX*=age*vec3(1.,height,1.);
	vec3 axis=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y);
	float rise=dot(axis,VERTEX);
	float y=MODEL_MATRIX[3].y;
	VERTEX+=axis*(clamp(y+rise,floor_level,ceiling)-y-rise)/max(.00001,dot(axis,axis));
	COLOR.rgb*=INSTANCE_CUSTOM.g*mix(vec3(1.13,1.2,.81),vec3(1.),age);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.94;
	SPECULAR=.06;
}
