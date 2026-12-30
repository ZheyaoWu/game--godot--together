shader_type canvas_item;
render_mode blend_add;
uniform float intensity;
uniform float motion;
uniform bool roaming;
uniform vec2 source;
uniform float facing;

// A broad window penumbra. Keep the lower field and centre of the tank clear.
void fragment(){
	vec2 uv=UV;
	float drift=.014*sin(motion*.13)+.008*sin(motion*.047);
	float strength=0.;
	if(roaming){
		vec2 delta=(uv-source)*vec2(1.65,1.);
		float r2=dot(delta,delta);
		strength=(.105*exp(-4.8*r2)+.051*exp(-1.4*r2))*smoothstep(.12,.94,facing);
	}else{
		float along=uv.x-.85*uv.y-drift;
		float pool=.067*exp(-8.*along*along)+.026*exp(-16.*(along-.64)*(along-.64));
		float falloff=1.-smoothstep(.0,.69,uv.y);
		float quiet=smoothstep(.04,.31,uv.y)*(1.-smoothstep(.26,.51,abs(uv.x-.5)));
		strength=(.011+pool)*falloff*(1.-.86*quiet);
	}
	COLOR=vec4(1.,.84,.59,intensity*strength);
}
