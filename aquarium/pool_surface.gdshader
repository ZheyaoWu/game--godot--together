shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D scene:hint_screen_texture,filter_linear_mipmap;
varying vec2 p;
float ripple(vec2 v,float t){
	float r=length(v);
	return sin(23.*r-4.*t)*exp(-1.71*r)*smoothstep(.0,.14,r);
}
float wave(vec2 v,float t){
	return .32*sin(v.x*6.+v.y*4.+1.5*t+sin(7.*v.y+t))+.16*sin(v.x*15.-v.y*9.-t*2.3)
	+ripple(v-vec2(1.65,-.73),t)+ripple(v+vec2(1.3,.57),t*.74);
}
void vertex(){
	p=VERTEX.xz;
	VERTEX.y+=.019*wave(p,TIME);
}
void fragment(){
	float h=wave(p,TIME);
	vec2 d=vec2(wave(p+vec2(.022,0.),TIME),wave(p+vec2(0.,.022),TIME))-h;
	vec2 uv=clamp(SCREEN_UV+d*.022,vec2(.001),vec2(.999));
	vec3 under=textureLod(scene,uv,1.28).rgb;
	float glint=pow(max(0.,1.-abs(p.y+.28*p.x+.42+d.x*2.6+d.y)*.73),8.);
	float shine=smoothstep(.19,.45,d.x+d.y*.7);
	ALBEDO=under*vec3(.78,.97,1.)+vec3(.018,.088,.098)+vec3(.74,.92,1.)*(glint*.38+shine*.29);
	ALPHA=.46+.32*shine;
}
