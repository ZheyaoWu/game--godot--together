shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform bool mountain=false;
varying vec3 p;
void vertex(){
	p=VERTEX;
	VERTEX.y+=.014*sin(p.x*7.+p.z*2.+TIME*2.5)+.009*sin(p.z*8.-TIME*3.);
}
void fragment(){
	vec2 q=p.xz+vec2(.06*TIME,-TIME*.33);
	float rip=sin(q.y*17.+q.x*4.+sin(q.x*8.-TIME))+sin(q.y*22.-q.x*3.5+2.*cos(q.y*2.4));
	float broken=sin(q.x*5.3+1.7*cos(q.y*4.))+cos(q.x*1.8-q.y*6.7+sin(q.y*12.));
	float glint=smoothstep(2.53,3.18,rip+broken*.72);
	float edge=pow(1.-abs(VIEW.y),3.);
	float leaves=.5+.21*sin(p.x*2.+p.z*.55+rip*.3)+.24*cos(p.x*.91+p.z*.6+1.2*rip);
	vec3 color=mix(vec3(.042,.065,.026),vec3(.22,.149,.047),leaves);
	if(mountain) color=mix(vec3(.023,.19,.18),vec3(.095,.44,.39),leaves);
	ALBEDO=mix(color,vec3(.3,.59,.69),edge)+glint*vec3(.86,.87,.6);
	ALPHA=clamp((mountain?.29:.48)+edge*.4+glint*.53,0.,.96);
	if(CAMERA_POSITION_WORLD.y<0.){
		ALBEDO=mix(vec3(.115,.075,.016),vec3(.59,.397,.134),leaves)+glint*.62;
		if(mountain) ALBEDO=mix(vec3(.018,.21,.24),vec3(.29,.75,.67),leaves)+glint*.6;
		ALPHA=.56+smoothstep(.61,.82,1.-abs(VIEW.y))*.64;
	}
}
