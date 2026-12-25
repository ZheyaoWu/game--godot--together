shader_type spatial;
render_mode world_vertex_coords;
void vertex(){
	vec3 v=INSTANCE_CUSTOM.xyz;
	float height=smoothstep(.0,.29,length(MODEL_MATRIX[1].xyz));
	float reach=pow(1.-UV.y,2.)*height;
	VERTEX.xz+=reach*vec2(.092*sin(TIME*1.3+VERTEX.z),.043*cos(TIME+VERTEX.x));
	if(v.z>.5){
		float t=TIME*2.6-VERTEX.z*3.1+VERTEX.x;
		float tip=smoothstep(-.75,.9,UV.y* -1.+.6);
		VERTEX.xz+=tip*(v.xy*(.19+.115*sin(t))+vec2(.034*cos(t),.014*sin(t*1.7)));
	}
}
void fragment(){
	float mid=abs(fract(UV.x*2.)-.5);
	float rib=1.-smoothstep(.0,.04,mid);
	float vein=pow(.5+.5*cos(92.*UV.y+mid*12.),6.);
	ALBEDO=pow(COLOR.rgb,vec3(1.55))*(1.14-.41*UV.y+.12*vein+.22*rib);
	BACKLIGHT=.29*ALBEDO;
	ROUGHNESS=.69;
}
