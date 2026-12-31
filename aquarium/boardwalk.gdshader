shader_type spatial;
varying vec3 p;
#include "shore_noise.gdshaderinc"
void vertex(){p=VERTEX;}
void fragment(){
	float seed=COLOR.r*37.;
	vec2 q=p.xz+seed;
	float v=p.z+.09*field(q*vec2(5.,3.))+.023*sin(18.*q.x);
	float fibre=field(vec2(q.x*11.,v*126.))-.5;
	float seam=1.-smoothstep(.48,.5,abs(p.z));
	float grain=field(vec2(q.x*3.,v*19.));
	ALBEDO=COLOR.rgb*(.81+.33*grain+.27*fibre)*(.62+.38*seam);
	ROUGHNESS=.65+.13*grain;
	NORMAL_MAP=vec3(.5,.5+.094*fibre+.13*sign(p.z)*(1.-seam),1.);
}
