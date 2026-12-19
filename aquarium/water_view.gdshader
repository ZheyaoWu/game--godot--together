shader_type spatial;
render_mode unshaded,depth_draw_never,cull_front;
// Absorption tint only. Never reproject the fish or the front glass.
void fragment(){
	float rim=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
	ALBEDO=vec3(.042,.245,.27);
	ALPHA=.034+.04*rim;
}
