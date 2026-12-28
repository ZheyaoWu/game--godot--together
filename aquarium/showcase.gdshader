shader_type canvas_item;
render_mode unshaded;

void fragment(){
	vec2 uv=UV;
	float light=exp(-2.6*uv.y)*(.79+.21*cos(6.*uv.x-2.1));
	vec3 water=mix(vec3(.026,.112,.154),vec3(.136,.46,.459),light);
	float x=uv.x+.18*uv.y;
	float beams=.5+.5*cos(18.*x+1.4*sin(8.*x)+.19*sin(TIME*.44));
	water+=vec3(.065,.148,.122)*light*pow(beams,3.)*(.7+.3*cos(74.*x));
	water+=vec3(.024,.083,.093)*(1.-smoothstep(.12,.9,length(uv-.5)));
	COLOR=vec4(water,1.);
}
