shader_type spatial;
void fragment(){
	float f=clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=COLOR.rgb*.58;
	EMISSION=COLOR.rgb*(.42+.84*f);
	ROUGHNESS=.38;
}
