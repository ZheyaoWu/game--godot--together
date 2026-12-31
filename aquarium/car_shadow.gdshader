shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
#include "res://lane.gdshaderinc"
varying vec2 ground_uv;
void vertex(){
	vec3 n=NORMAL;
	ground_uv=VERTEX.xz;
	on_road(VERTEX,n,INSTANCE_CUSTOM,1.,TIME);
	VERTEX.y-=.006;
}
void fragment(){
	vec2 edge=abs(ground_uv)/vec2(1.41,.76);
	float occlusion=1.-smoothstep(.48,1.,length(edge*edge));
	ALBEDO=vec3(.006,.009,.012);
	ALPHA=.68*occlusion;
}
