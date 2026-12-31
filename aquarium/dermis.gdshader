shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 q=p.yz+.31*p.x;
	float grain=field(q*965.)-.5;
	float fine=1.-smoothstep(.0005,.0019,length(fwidth(q)));
	ALBEDO=COLOR.rgb*(.95+.16*field(q*93.)+.13*grain*fine);
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	ROUGHNESS=.64+.13*grain;
	SPECULAR=.18;
	BACKLIGHT=ALBEDO*vec3(.24,.083,.03);
}
