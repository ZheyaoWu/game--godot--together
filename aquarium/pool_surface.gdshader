shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D scene:hint_screen_texture,filter_linear;
varying vec2 p;
float ripple(vec2 v,float t){
	float r=length(v);
	return sin(11.*r-3.*t)*exp(-1.44*r)*(.54+.4*sin(t*.67))*smoothstep(.0,.14,r);
}
float wave(vec2 v,float t){
	return .42*cos(v.x*.64)*sin(t*1.27)+.25*cos(v.y*.98)*sin(t*1.89+.32)
	+.18*sin(v.x*2.4+v.y*1.5+t*1.76+sin(1.4*v.y+.7*t))
	+.46*(ripple(v-vec2(1.65,-.73),t)+ripple(v+vec2(1.3,.57),t*.74));
}
void vertex(){
	p=VERTEX.xz;
	float shore=min(4.9-abs(p.x),3.2-abs(p.y));
	VERTEX.y+=.024*wave(p,TIME)+.006*exp(-max(shore,0.)*63.);
}
void fragment(){
	float h=wave(p,TIME);
	vec2 d=vec2(wave(p+vec2(.022,0.),TIME),wave(p+vec2(0.,.022),TIME))-h;
	vec2 uv=clamp(SCREEN_UV+d*.022,vec2(.001),vec2(.999));
	vec3 under=textureLod(scene,uv,0.).rgb;
	float glint=pow(max(0.,1.-abs(p.y+.28*p.x+.42+d.x*5.1+d.y*2.)*.73),8.);
	float shine=smoothstep(.038,.105,d.x+d.y*.7);
	float shore=min(4.9-abs(p.x),3.2-abs(p.y));
	float edge=(1.-smoothstep(.0,.024,shore))*(.4+.27*sin(p.x*12.+p.y*15.+TIME*1.9));
	vec3 n=normalize(vec3(-d.x,1.,-d.y));
	float fresnel=pow(1.-abs(dot(n,(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz)),3.);
	ALBEDO=under*vec3(.88,.99,1.)+vec3(.009,.037,.044)+vec3(.67,.93,1.)*(glint*.26+shine*.32+edge+fresnel*.23);
	ALPHA=clamp(.29+.32*shine+.36*fresnel+edge,.25,.88);
}
