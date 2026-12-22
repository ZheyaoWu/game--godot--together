shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
uniform sampler2D image : filter_linear, repeat_disable;
void fragment(){
	float grazing=1.-abs(dot(NORMAL,VIEW));
	vec2 edge=min(UV,1.-UV);
	float border=1.-smoothstep(0.,.024,min(edge.x,edge.y));
	float ripple=sin(UV.x*21.+TIME*1.4+sin(UV.y*36.))*exp(-edge.y*24.);
	vec2 uv=vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+vec2(.001,.004)*ripple;
	vec3 scene=texture(image,uv).rgb;
	ALBEDO=scene*vec3(.81,.98,1.)+.043*border*vec3(.55,.91,1.);
	ALPHA=(.19+.61*smoothstep(.18,.85,grazing))*(1.-.56*border);
}