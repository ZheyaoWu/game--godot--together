shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
#include "shore_noise.gdshaderinc"
void vertex(){p=VERTEX;}
void fragment(){
	vec2 q=p.xz+vec2(.15,1.2)*p.y;
	float m=field(q*.84)+.43*field(q*3.);
	float band=p.y*.88+p.x*.33+p.z*.14+.21*m;
	float line=abs(sin(band*8.3+.37*field(q*7.)));
	float grain=field(q*19.)-.5;
	float breakage=1.-smoothstep(.01,.15,line);
	float wet=1.-smoothstep(-56.8,-55.22,p.y-.46*m);
	if(p.z<172.)wet=1.-smoothstep(-53.76,-52.8,p.y-.35*m);
	ALBEDO=COLOR.rgb*(.58+.39*m+.24*grain-.23*breakage)*(1.-.4*wet);
	ROUGHNESS=.83-.56*wet+.07*grain;
	NORMAL=normalize(NORMAL+vec3(grain,breakage-.17,0.)*.18);
}
