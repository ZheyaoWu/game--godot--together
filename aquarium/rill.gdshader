shader_type spatial;
render_mode cull_disabled,depth_draw_never;
void vertex(){
	float rip=sin(UV.y*53.-TIME*18.+cos(UV.x*TAU*3.));
	VERTEX+=NORMAL*(rip*.003+.002*sin(UV.y*93.-TIME*24.))*UV.y;
}
void fragment(){
	float streak=sin(UV.x*TAU*5.+cos(UV.y*17.-TIME*10.));
	float bead=smoothstep(.56,1.,sin(UV.y*43.-TIME*19.+streak));
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	ALBEDO=mix(vec3(.047,.19,.16),vec3(.73,.89,.9),.38+.27*streak+.24*bead+.09*rim);
	ROUGHNESS=.09;
	ALPHA=.25+.13*streak+.24*bead+.35*rim;
}
