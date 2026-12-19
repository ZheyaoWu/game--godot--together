shader_type spatial;
render_mode unshaded,depth_draw_never;
uniform float sun;
varying vec3 pt;
float hash(vec2 p){return fract(sin(dot(p,vec2(21.75,76.22)))*1764.92);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pt.xz+pt.y*vec2(.52,1.21);
	p+=.16*sin(p.yx*1.7+TIME*.85)+.13*sin(TIME*.57+p);
	float light=smoothstep(.51,.64,.48*noise(p*.57)+.34*noise(p*1.8)+.18*noise(p*5.));
	ALBEDO=mix(vec3(.05,.053,.025),vec3(1.,.73,.28),light);
	ALPHA=sun*.53*(1.-smoothstep(3.,12.,pt.z));
}
