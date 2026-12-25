shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying float rib;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float breeze=sin(TIME*1.65+p.z*.95+p.x*.43)+.31*sin(TIME*2.2+p.y*3.);
	VERTEX.x+=.053*breeze*UV.y*UV.y;
	VERTEX.z+=.023*cos(TIME+p.x)*UV.y;
	rib=UV.x;
	tint=COLOR.rgb*(.65+.46*UV.y);
}
void fragment(){
	float vein=1.-smoothstep(.02,.13,abs(rib));
	ALBEDO=tint*(.86+.19*vein+.11*rib);
	ROUGHNESS=.92;
	SPECULAR=.1;
	BACKLIGHT=.42*tint;
}