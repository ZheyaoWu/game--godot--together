shader_type spatial;
render_mode unshaded,depth_draw_never,cull_back;
uniform vec2 half_extent;
uniform bool circular;
void fragment(){
	vec2 q=abs((UV-.5)*(half_extent*2.+2.1));
	vec2 d=q-half_extent;
	float gap=circular ? length(q)-half_extent.x : length(max(d+.38,vec2(0.)))+min(max(d.x,d.y)+.38,0.)-.38;
	ALBEDO=vec3(.039,.017,.011);
	ALPHA=.29*(1.-smoothstep(-.52,1.,gap))+.22*(1.-smoothstep(-.14,.21,gap));
}
