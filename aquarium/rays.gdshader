shader_type canvas_item;
render_mode blend_add;
uniform float intensity;
uniform float motion;
void fragment(){
	vec2 uv=UV;
	float x=(uv.x+.28)/(uv.y+.81);
	float beams=pow(.5+.5*sin(x*38.+.45*sin(motion*.25)+sin(x*17.)),5.);
	beams+=.34*pow(.5+.5*sin(x*123.+sin(motion*.4)),8.);
	float dust=length(fract(uv*vec2(84.,53.)+vec2(motion*.08,sin(motion*.4+uv.x*54.)*.14))-.5);
	beams+=.64*(1.-smoothstep(.0,.075,dust));
	COLOR=vec4(1.,.83,.48,intensity*(.045+.19*beams)*(1.-smoothstep(.05,.95,uv.y)));
}
