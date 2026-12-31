shader_type spatial;
#include "shore_noise.gdshaderinc"
varying vec3 p;
varying float seed;
void vertex(){
	p=VERTEX;
	seed=MODEL_MATRIX[3].z*1.736;
}
void fragment(){
	float y=abs(p.z)>.499?p.y*.23:p.z;
	vec2 q=vec2(p.x*4.+seed,y);
	float swirl=field(q*vec2(2.,3.));
	float knot=length((vec2(fract(q.x)-.5,y-.17*sin(seed)))*vec2(.8,1.9));
	float flow=y+.079*swirl+.027*sin(5.*q.x)+.038*exp(-5.*knot);
	float aa=1.-smoothstep(.004,.035,fwidth(flow));
	float grain=field(vec2(q.x*3.,flow*45.))-.5;
	float fibre=field(vec2(q.x*11.,flow*254.))-.5;
	float line=pow(abs(sin(flow*201.+grain*3.)),7.);
	float edge=smoothstep(.433,.503,abs(y));
	float wear=.6*edge+.42*field(q*6.);
	ALBEDO=mix(COLOR.rgb,vec3(.39,.315,.233),.24*wear)*(.91+.26*swirl+.41*grain+aa*(.36*fibre-.135*line)-.24*exp(-10.*knot));
	ALBEDO*=.8+.19*smoothstep(-.42,.48,p.y);
	ROUGHNESS=.69+.19*grain-.095*wear;
	SPECULAR=.24;
	NORMAL_MAP=vec3(.5,.5+.061*fibre*aa+.026*grain+.12*sign(y)*edge,1.);
}
