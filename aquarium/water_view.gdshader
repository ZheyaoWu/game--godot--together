shader_type spatial;
render_mode unshaded,depth_draw_never,cull_front;
// Absorption tint only. Never reproject the fish or the front glass.
uniform float bloom=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float rim=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
	float depth=clamp(.5-local.y/3.28,0.,1.);
	float x=local.x+.4*local.y+.12*sin(local.x*6.+TIME*.37);
	float shaft=pow(.5+.5*cos(7.2*x+.64*sin(4.*x+TIME*.49)),8.)*(1.-depth);
	ALBEDO=mix(vec3(.064,.41,.43),vec3(.013,.15,.21),depth)+vec3(.45,.72,.82)*shaft;
	ALPHA=.009+.057*rim+.016*depth+.033*shaft;
	ALBEDO=mix(ALBEDO,vec3(.18,.34,.035),smoothstep(0.,.25,bloom));
	ALPHA+=bloom*(.42+.2*depth);
}
