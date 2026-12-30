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
	float edge=min(4.16-abs(p.x),1.48-abs(p.y));
	VERTEX.y+=.015*wave(p,TIME)*smoothstep(0.,.16,edge)+.018*exp(-42.*edge);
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
	vec3 n=normalize(mat3(VIEW_MATRIX)*vec3(-.76*slope.x,1.,-.76*slope.y));
	float fresnel=.02+.98*pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),5.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float window=smoothstep(.04,.17,ray.y)*(1.-smoothstep(.25,.56,ray.y));
	float caustic=pow(max(0.,1.-abs(ray.y-.21)*5.),5.)*window;
	float rim=exp(-63.*min(4.16-abs(p.x),1.48-abs(p.y)));
	if(!mirror_on)reflected=mix(vec3(.055,.25,.31),vec3(.73,.96,1.),window);
	float light=.36*rim+.37*caustic+.048*crest+.24*smoothstep(.18,.51,slope.y)+.11*pow(crest,4.);
	ALBEDO=reflected+sun*light*vec3(.85,.95,1.);
	ALPHA=fill*(mirror_on?.84+.14*fresnel:.027+.34*fresnel+.42*light);
}
