shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec2 flow_source=vec2(20.);
uniform float fill=1.;
uniform float sun=1.;
uniform bool mirror_on=false;
uniform sampler2D reflection:filter_linear,repeat_disable;
varying vec2 p;
float wave(vec2 v,float t){
	float d=length(v-flow_source);
	return sin(v.x*5.+v.y*8.+t+sin(v.y*5.-t))*.42 +sin(v.y*22.+v.x*7.-t*1.7)*.21+
	sin(25.*d-t*4.)*exp(-.65*d)+sin(35.*v.y+cos(v.x*9.+t)*2.+t)*.13;
}
void vertex(){
	p=VERTEX.xz;
	VERTEX.y+=.016*wave(p,TIME);
}
void fragment(){
	float h=wave(p,TIME);
	vec2 slope=vec2(wave(p+vec2(.023,0.),TIME),wave(p+vec2(0.,.023),TIME))-h;
	// The projected vertical ripple is strongest at grazing angles.
	float swell=.5+.5*sin(p.y*8.+1.4*sin(p.x*3.2+TIME*.58)+TIME*.74);
	vec2 uv=SCREEN_UV+vec2(slope.x*.18,slope.y*.22-.018-.085*swell);
	uv.y=max(uv.y,.003);
	vec3 reflected=vec3(.14,.43,.5)*sun;
	if(mirror_on){reflected=texture(reflection,vec2(uv.x,1.-uv.y)).rgb*vec3(.72,.92,1.);
		reflected=mix(reflected,reflected*reflected,.32);}
	float crest=pow(max(0.,1.-abs(slope.y+.31*slope.x-.09)*6.),6.);
	float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),4.);
	float light=.063*crest+.36*smoothstep(.25,.4,slope.y)+.21*pow(crest,6.);
	ALBEDO=reflected+sun*light*vec3(.85,.95,1.);
	ALPHA=fill*(mirror_on?.84+.14*fresnel:.055+.16*fresnel+.48*light);
}
