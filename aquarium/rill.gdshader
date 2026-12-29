shader_type spatial;
render_mode cull_disabled,depth_draw_never;
void fragment(){
	float streak=sin(UV.x*31.+cos(UV.y*17.-TIME*10.));
	float bead=smoothstep(.56,1.,sin(UV.y*43.-TIME*19.+streak));
	ALBEDO=vec3(.49,.88,.95)+vec3(.18)*bead;
	ROUGHNESS=.13;
	ALPHA=.38+.21*streak+.24*bead;
}
