shader_type spatial;
render_mode cull_disabled;
varying vec3 hue;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	hue=INSTANCE_CUSTOM.rgb;
	if(INSTANCE_CUSTOM.a>.5){
		hue*=COLOR.rgb;
		VERTEX.x+=.024*(VERTEX.y+.5)*(sin(p.z*.55+TIME*1.7)+.3*sin(TIME*3.+p.x));
		NORMAL=normalize(NORMAL*sign(.001+NORMAL.y)+vec3(0.,.6,0.));
	}
}
void fragment(){
	ALBEDO=hue;
	ROUGHNESS=.83;
}
