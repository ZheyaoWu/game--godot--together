shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform bool breaker=false;
uniform float shift=0.;
uniform float phase=0.;
varying vec3 pos;
float wave(vec2 q){
	return sin(q.x*2.7+sin(q.y*2.8+TIME)*1.7+TIME)+cos(q.y*4.+sin(q.x*2.5-TIME)*1.5-TIME*.72);
}
#include "shore_noise.gdshaderinc"
void vertex(){
	pos=VERTEX;
	VERTEX.y+=wave(pos.xz*.4)*.054;
	if(breaker)VERTEX.y+=.91*exp(-2.8*pow(abs(phase-4.37-shift),2.))+.73*sin(TIME*2.+pos.z*.68+shift)+.27*cos(pos.x*1.2+TIME);
}
void fragment(){
	float r=length(pos.xz);
	float v=wave(pos.xz);
	float filament=1.-smoothstep(.035,.2,abs(v+.6*wave(pos.xz*2.)));
	float arc=1.-smoothstep(.1,.85,abs(r-4.5+.6*v));
	float rise=exp(-2.6*pow(abs(phase-4.37-shift),2.));
	if(breaker){
		ALBEDO=mix(vec3(.11,.53,.56),vec3(.9,1.,.97),filament+arc*.59);
		ALPHA=(1.-smoothstep(4.,7.5,r))*(.43+rise*.56)*(.52+filament+arc);
	}else{
		vec2 q=pos.xz;
		vec2 slope=vec2(wave(q+vec2(.04,0.))-v,wave(q+vec2(0.,.04))-v);
		float grain=field(q*vec2(3.,9.)+vec2(TIME*.37,TIME*.8));
		NORMAL=normalize(NORMAL+vec3(slope,-.05)*.43);
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float fleck=smoothstep(.73,1.16,grain+.12*v);
		ALBEDO=mix(vec3(.018,.198,.177),vec3(.51,.76,.83),.09+.51*rim+.43*fleck+.11*filament);
		ALPHA=.21+.036*v+.39*rim+.32*fleck+.066*filament;
	}
	ROUGHNESS=.21;
	SPECULAR=.14;
}
