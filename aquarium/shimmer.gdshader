shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec2 flow_source=vec2(20.);
uniform float fill=1.;
uniform float sun=1.;
uniform bool mirror_on=false;
uniform sampler2D reflection:filter_linear,repeat_disable;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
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
	vec2 uv=SCREEN_UV+slope*.026;
	vec3 through=texture(scene,uv).rgb;
	vec3 reflected=mirror_on?texture(reflection,vec2(uv.x,1.-uv.y)).rgb:texture(scene,uv+vec2(0.,.044)).rgb;
	float crest=pow(max(0.,1.-abs(slope.y+.31*slope.x-.09)*6.),6.);
	float fresnel=pow(1.-abs(dot(NORMAL,VIEW)),4.);
	float light=.24*crest+.35*smoothstep(.15,.32,slope.y);
	ALBEDO=mix(through,reflected,mirror_on?.61+.3*fresnel:.08+.38*fresnel)*vec3(.88,.985,1.)+sun*(vec3(.008,.032,.036)+light*vec3(.76,.91,1.));
	ALPHA=fill*(.36+.39*fresnel+.22*light);
}
