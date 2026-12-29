shader_type spatial;
render_mode cull_disabled;
void vertex(){
	VERTEX.x+=UV.x*(.023*sin(VERTEX.z*3.+TIME*1.4)+.012*sin(VERTEX.x*5.+TIME*.7));
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.69;
	BACKLIGHT=COLOR.rgb*.32;
}
