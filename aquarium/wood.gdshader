shader_type spatial;
uniform vec3 honey : source_color = vec3(0.84,0.48,0.22);
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	float x=local.x;
	float y=local.z + local.y;
	float v=y*40.0+sin(x*1.8+y*3.0)*0.8+sin(x*0.67+y*10.0)*1.3;
	float fibres=sin(v+sin(v*.45))*.05+sin(v*3.6+x*.8)*.03;
	float grain=sin(v*.25)*.10+fibres*(1.0-smoothstep(.4,3.0,fwidth(v)));
	ALBEDO=honey*(.89+grain);
	ROUGHNESS=.39+grain*.28;
}
