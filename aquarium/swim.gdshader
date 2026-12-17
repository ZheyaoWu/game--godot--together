shader_type spatial;
render_mode cull_disabled;
uniform float phase;
uniform float power;
uniform float steering;
uniform float origin;
void vertex(){
	float x = VERTEX.x + origin;
	float u = clamp((0.12-x)/0.59,0.,1.);
	float r = max(0.,-x-0.47);
	float wave = phase-1.32*u-3.65*r;
	float amp = power*(0.145*u*u+0.34*r);
	VERTEX.z += amp*sin(wave)-steering*(0.045*u*u+0.16*r);
	VERTEX.x += amp*0.37*sin(wave)*sin(wave);
	VERTEX.y += r*0.052*sin(wave+VERTEX.y*5.);
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.65;
}
