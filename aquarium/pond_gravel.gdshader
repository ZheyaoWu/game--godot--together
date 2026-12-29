shader_type spatial;
render_mode cull_disabled;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
	float t=TIME*.63;
	float wave=sin(13.*p.x+sin(p.y*8.+t))+cos(14.*p.y+sin(13.*p.x-t));
	float light=1.-smoothstep(.015,.17,abs(wave+.13*sin(28.*p.x+t)));
	float grit=fract(52.982*fract(dot(floor(p*240.),vec2(.06711,.00584))));
	float ripple=.5+.5*sin(p.x*9.+p.y*7.+sin(11.*p.y));
	vec3 sand=mix(vec3(.023,.106,.096),vec3(.23,.29,.19),.24+.29*ripple+.23*grit);
	ALBEDO=sand*(.85+.54*light)*(.72+.28*smoothstep(.72,.92,UV.x));
	ROUGHNESS=.89;
}
