shader_type spatial;
render_mode cull_disabled;
varying float pleat;
void vertex(){
	float w=UV.y;
	pleat=sin(UV.x*43.+w*1.3);
	VERTEX.z+=pleat*.21+.08*sin(UV.x*86.)+w*w*(.63+.41*sin(TIME*1.5+w*6.+UV.x*1.5));
	VERTEX.x+=w*w*.34*sin(TIME*1.25+w*3.);
	VERTEX.y+=.09*pleat*w;
}
void fragment(){
	ALBEDO=vec3(1.,.85,.62)*(.9+.09*pleat);
	ALPHA=.74+.12*pleat+.1*step(.978,UV.y);
	ROUGHNESS=.95;
}
