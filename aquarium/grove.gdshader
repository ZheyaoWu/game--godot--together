shader_type spatial;
render_mode cull_disabled;
varying vec3 loc;
void vertex(){
	float y=VERTEX.y;
	vec2 gap=vec2(4.9,3.2)-abs(VERTEX.xz);
	float sway=smoothstep(.02,.32,min(gap.x,gap.y));
	VERTEX.x+=sway*.033*y*sin(TIME*1.16+VERTEX.z*2.+y);
	VERTEX.z+=sway*.015*y*sin(TIME*.85+VERTEX.x*1.7);
	loc=VERTEX;
}
void fragment(){
	float v=sin(6.*loc.x+TIME+sin(5.*loc.z))+cos(8.*loc.z-.77*TIME+loc.x*2.);
	float light=.45+.32*loc.y+.35*pow(1.-min(1.,abs(v)),8.);
	ALBEDO=COLOR.rgb*light;
	EMISSION=COLOR.rgb*.15*light;
	ROUGHNESS=.91; SPECULAR=.13;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
