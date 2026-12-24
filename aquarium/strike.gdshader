shader_type canvas_item;
void fragment(){
	vec2 p=UV;
	float shaft=p.x+p.y*.35;
	float rays=pow(.5+.5*cos(shaft*26.+sin(shaft*61.+TIME*.51)),4.);
	vec3 c=mix(vec3(.035,.12,.2),vec3(.065,.51,.56),pow(1.-p.y,2.));
	c+=vec3(.41,.74,.73)*(.64+rays*.36)*pow(max(0.,1.-length((p-vec2(.68,.01))*vec2(1.6,1.))),3.);
	for(int i=0;i<3;i++){
		vec2 q=p*vec2(28.,16.)/(float(i)+1.)+vec2(TIME*.13,TIME*.44);
		float seed=fract(sin(dot(floor(q),vec2(17.73,23.15)))*4537.);
		c+=vec3(.94,.89,.66)*seed*seed*.54*(1.-smoothstep(.01,.053,length(fract(q)-vec2(seed,.2+.6*seed))));
	}
	COLOR=vec4(c,1.);
}
