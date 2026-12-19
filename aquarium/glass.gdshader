shader_type spatial;
render_mode depth_draw_never, cull_back, specular_schlick_ggx;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float f=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),4.);
	vec2 margin=min(UV,1.-UV);
	float edge=min(margin.x,margin.y);
	float bevel=1.-smoothstep(.001,.012,edge);
	float line=1.-smoothstep(.0001,.0018,abs(edge-.006));
	vec3 sight=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float ray=world.x+.37*world.y+1.3*sight.x;
	float window=1.-smoothstep(.02,.38,abs(ray+2.46));
	window+=.6*(1.-smoothstep(.01,.06,abs(ray+2.99)));
	window*=smoothstep(.2,3.6,world.y);
	float gleam=.7*line+.1*window+.19*f;
	ALBEDO=mix(vec3(.43,.77,.81),vec3(.09,.42,.39),bevel);
	EMISSION=vec3(.65,.95,1.)*(gleam+.1*bevel);
	ALPHA=clamp(.017+.22*f+.14*bevel+.32*line+.08*window,0.,.79);
	ROUGHNESS=.095;
	SPECULAR=.55;
}
