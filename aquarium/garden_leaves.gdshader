shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
	local=VERTEX;
	VERTEX.x+=UV.x*(.023*sin(VERTEX.z*3.+TIME*1.4)+.012*sin(VERTEX.x*5.+TIME*.7));
}
void fragment(){
	float distance_rib=abs(UV.y);
	float rib=1.-smoothstep(.0,.061+fwidth(UV.y),distance_rib);
	float stem=dot(local,vec3(97.,137.,83.))-distance_rib*3.6;
	float veins=pow(.5+.5*sin(stem),12.)*(1.-smoothstep(.3,2.4,fwidth(stem)));
	float light=.5+.5*sin(local.z*9.+sin(local.x*8.+TIME*.39)+local.y*7.);
	ALBEDO=COLOR.rgb*(.8+.17*light+.079*veins+.21*rib);
	ROUGHNESS=.48+.19*distance_rib;
	BACKLIGHT=COLOR.rgb*(.39-.22*rib);
}
