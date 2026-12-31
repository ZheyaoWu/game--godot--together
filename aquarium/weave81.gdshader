shader_type spatial;
uniform vec4 dye : source_color;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=UV*75.;
	float threads=sin(p.x)*sin(p.y)*.062*(1.-smoothstep(.5,3.2,length(fwidth(p))));
	float nap=sin(dot(local,vec3(12.,8.,5.)))*cos(local.z*18.+local.x*7.);
	ALBEDO=dye.rgb*(1.+threads+.035*nap);
	ROUGHNESS=.91;
	RIM=.17;
	RIM_TINT=.85;
}
