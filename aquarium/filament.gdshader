shader_type spatial;
render_mode cull_disabled;
uniform float glow=0.;
void fragment(){
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
	vec3 amber=vec3(1.,.63,.28);
	ALBEDO=COLOR.rgb*.78;
	ROUGHNESS=.31;
	EMISSION=mix(COLOR.rgb,amber,.18)*(.94+glow*2.4+rim*.76);
}
