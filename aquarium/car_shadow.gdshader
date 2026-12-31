shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
#include "res://lane.gdshaderinc"
varying vec2 ground_uv;
void vertex(){
	vec3 n=NORMAL;
	ground_uv=VERTEX.xz;
	on_road(VERTEX,n,INSTANCE_CUSTOM,1.,TIME);
	VERTEX.y-=INSTANCE_CUSTOM.z< -600.?.037:(INSTANCE_CUSTOM.z>0.?.056:.067);
}
void fragment(){
	vec2 edge=abs(ground_uv)/vec2(1.41,.76);
	float occlusion=1.-smoothstep(.48,1.,length(edge*edge));
	ALBEDO=vec3(.006,.009,.012);
	float contact=1.-smoothstep(.04,.19,length(abs(ground_uv)-vec2(.709,.421)));
	ALPHA=.69*occlusion+.25*contact;
}
