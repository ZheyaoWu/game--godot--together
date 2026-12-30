shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform vec2 impact;
uniform float day=1.;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
}
void fragment(){
	vec2 q=p*17.;
	float t=TIME*.72;
	float wave=sin(q.y+t+sin(q.x*.48+t))+sin(q.x*.62+q.y*.87-t)+sin(q.y*2.1+cos(q.x-t));
	float glint=smoothstep(2.44,2.97,wave);
	float edge=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	float r=length(p-impact);
	float ripples=sin(51.*r-TIME*7.+.35*wave);
	float ring=smoothstep(.71,.99,ripples)*exp(-r*3.5);
	float froth=(1.-smoothstep(.014,.092,r))*(.76+.23*sin(TIME*21.));
	float reflection=.5+.5*sin(3.*p.x+wave*.39+1.7*p.y);
	float arc=pow(reflection,5.)*smoothstep(-.75,.8,wave);
	ALBEDO=mix(vec3(.021,.26,.32),vec3(.78,.96,.99),clamp(.67*glint+.34*edge+ring*1.42+froth+.23*arc,0.,1.));
	ALBEDO*=mix(vec3(.21,.32,.52),vec3(1.),day);
	ALPHA=clamp(.104+.009*wave+.14*glint+.25*edge+ring*.57+.61*froth+.069*arc,.08,.91);
}
