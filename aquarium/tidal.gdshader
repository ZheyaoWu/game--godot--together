shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform bool breaker=false;
uniform float shift=0.;
uniform float phase=0.;
varying vec3 pos;
float wave(vec2 q){
	return sin(q.x*2.7+sin(q.y*2.8+TIME)*1.7+TIME)+cos(q.y*4.+sin(q.x*2.5-TIME)*1.5-TIME*.72);
}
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
		ALBEDO=mix(vec3(.015,.47,.46),vec3(.72,1.,.88),filament*.62);
		ALPHA=.27+.08*v+.18*filament;
	}
	ROUGHNESS=.39;
	SPECULAR=.14;
}
