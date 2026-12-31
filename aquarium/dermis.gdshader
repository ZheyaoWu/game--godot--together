shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
instance uniform bool studio = false;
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
	if (studio) {
		float light=dot(mat3(INV_VIEW_MATRIX)*NORMAL,normalize(vec3(-.37,.77,-.51)));
		EMISSION=ALBEDO*vec3(1.07,1.086,1.11)*(.83+.28*smoothstep(-.12,.18,light));
		ALBEDO=vec3(0.);
	}
	BACKLIGHT=ALBEDO*vec3(.24,.083,.03);
}
