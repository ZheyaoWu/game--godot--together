shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying vec2 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 q=p*17.;
	float t=TIME*.72;
	float wave=sin(q.y+t+sin(q.x*.48+t))+sin(q.x*.62+q.y*.87-t)+sin(q.y*2.1+cos(q.x-t));
	float glint=smoothstep(2.25,2.97,wave);
	float edge=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	ALBEDO=mix(vec3(.025,.38,.44),vec3(.89,1.,.91),glint+.42*edge);
	ALPHA=.115+.025*wave+.38*glint+.2*edge;
}
