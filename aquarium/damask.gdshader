shader_type spatial;
render_mode cull_disabled;
uniform vec3 linen:source_color;
uniform float side;
uniform float reach;
uniform float pleats;
uniform float cover;
varying vec2 weave;
varying float fall;
void vertex(){
	float u=.5-side*VERTEX.x/reach;
	float v=UV.y;
	float pack=clamp(4.6/reach,.124,.195);
	float open=mix(pack,1.,cover);
	float lag=sin(3.14159*cover)*v*v*.024;
	float wave=6.283185*(u*pleats+.062*v*sin(u*16.)+.043*v*v*cos(u*38.));
	float flap=sin(wave)+.13*sin(wave*2.);
	float amplitude=.155+.079*cover;
	VERTEX.x=side*reach*(.5-u*(open-lag));
	VERTEX.z+=amplitude*flap+.035*sin(u*16.+v*2.)+.058*side;
	VERTEX.y+=.044*v*flap;
	float slope=amplitude*6.283185*pleats*(cos(wave)+.26*cos(2.*wave))/(reach*open);
	NORMAL=normalize(vec3(side*slope,.013,1.));
	fall=flap;
	weave=vec2(u*reach,VERTEX.y);
}
void fragment(){
	vec2 p=weave*vec2(37.,51.);
	vec2 thread=sin(p*6.283185)*(1.-smoothstep(vec2(.14),vec2(.65),fwidth(p)));
	float grain=fract(sin(dot(floor(weave*vec2(14.,2.)),vec2(12.47,38.23)))*873.4);
	float trim=1.-smoothstep(.013,.036,abs(weave.x-reach+.101));
	float hem=1.-smoothstep(.001,.003,abs(UV.y-.963));
	float ao=.8+.18*fall;
	ao*=smoothstep(0.,.082,UV.y)*.29+.71;
	ao*=1.-.3*smoothstep(.9,1.,UV.y);
	vec3 silk=mix(linen,vec3(.56,.32,.095),trim*.67+hem*.29);
	ALBEDO=silk*ao*(.98+.04*grain+.045*(thread.x+thread.y));
	ROUGHNESS=.92;
	RIM=.23;
	RIM_TINT=.87;
}
