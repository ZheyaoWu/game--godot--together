shader_type spatial;
render_mode cull_disabled;
#include "littoral.gdshaderinc"
varying vec3 p;
varying float up;
void vertex(){
	p=VERTEX;
	up=abs(NORMAL.y);
}
void fragment(){
	float h;
	vec3 stone=weather(p,up,1.48,h);
	float damp=field(p.xz*1.62)+.36*field(p.xz*5.);
	float tide=mix(-53.67,-56.7,smoothstep(171.,176.,p.z));
	float edge=p.y-tide-.46*damp;
	float wet=1.-smoothstep(-.17,.97,edge);
	float salt=exp(-abs(edge-.63)*12.)*smoothstep(.37,.93,damp);
	float algae=wet*smoothstep(.41,.89,damp)*smoothstep(-.51,.24,edge);
	stone=mix(stone,stone*vec3(.54,.87,.41),algae);
	ALBEDO=stone*(.54+COLOR.r*2.4)*(1.-.56*wet)+.088*salt;
	ROUGHNESS=.79-.58*wet;
	SPECULAR=.28+.17*wet;
	NORMAL=crag_normal(faceforward(NORMAL,-VIEW,NORMAL),VERTEX,h*.73);
}
