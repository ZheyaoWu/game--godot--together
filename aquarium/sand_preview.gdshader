shader_type canvas_item;
uniform sampler2D masks : filter_linear, repeat_disable;
uniform float slot;
uniform float flip;
uniform vec4 sand_color : source_color;
void fragment(){
	vec2 uv=(UV-.5)*vec2(8.28/8.4,2.934/3.)+.5;
	float m=texture(masks,vec2(uv.x,(uv.y+slot)/8.)).r;
	float stripe=step(.85,fract((FRAGCOORD.x+FRAGCOORD.y)/22.));
	COLOR=vec4(mix(sand_color.rgb,vec3(.49,1.,.85),.17+.44*stripe),(.5+flip*(m-.5))*.68);
}
