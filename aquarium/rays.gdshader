shader_type canvas_item;
render_mode blend_add;
uniform float intensity;
uniform float motion;
uniform bool roaming;
uniform vec2 source;
uniform float facing;
void fragment(){
	vec2 uv=UV;
	float x=(uv.x+.28)/(uv.y+.81);
	if(roaming) x=(uv.x-source.x)/max(.18,uv.y-source.y+.43);
	float beams=pow(.5+.5*sin(x*38.+.45*sin(motion*.25)+sin(x*17.)),5.);
	beams+=.34*pow(.5+.5*sin(x*123.+sin(motion*.4)),8.);
	float dust=length(fract(uv*vec2(84.,53.)+vec2(motion*.08,sin(motion*.4+uv.x*54.)*.14))-.5);
	beams+=.64*(1.-smoothstep(.0,.075,dust));
	float strength=(.045+.19*beams)*(1.-smoothstep(.05,.95,uv.y));
	if(roaming){
		float radial=length((uv-source)*vec2(1.65,1.));
		float edge=pow(abs(uv.x*2.-1.),7.)*.046;
		strength=mix(edge,(strength+.32*exp(-radial*3.))*exp(-radial*.88),smoothstep(.03,.86,facing));
	}
	COLOR=vec4(1.,.83,.48,intensity*strength);
}
