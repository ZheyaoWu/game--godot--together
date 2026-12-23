shader_type spatial;
render_mode world_vertex_coords;
void vertex(){
	vec3 v=INSTANCE_CUSTOM.xyz;
	if(v.z>.5){
		float t=TIME*2.6-VERTEX.z*3.1+VERTEX.x;
		float tip=smoothstep(-.75,.9,UV.y* -1.+.6);
		VERTEX.xz+=tip*(v.xy*(.19+.115*sin(t))+vec2(.034*cos(t),.014*sin(t*1.7)));
	}
}
void fragment(){
	ALBEDO=COLOR.rgb*(1.1-.26*UV.y);
	ROUGHNESS=.69;
}