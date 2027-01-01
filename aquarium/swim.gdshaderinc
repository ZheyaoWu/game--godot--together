uniform float display_bend=0.;
uniform int pattern=-1;
uniform vec3 ink;
uniform vec3 accent;
uniform vec3 root_color;
uniform float intensity=1.;
varying vec2 pigment;
float grain_id(vec2 p){
	return fract(sin(dot(p,vec2(75.31,19.57)))*1245.2);
}
uniform vec3 inherited=vec3(0.);
uniform float individual=0.;
float stipple(vec2 p){
	vec2 cell=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(grain_id(cell),grain_id(cell+vec2(1,0)),t.x),
		mix(grain_id(cell+vec2(0,1)),grain_id(cell+1.),t.x),t.y);
}
// Each cell deforms in fish space and stays on the same scale during motion.
float filigree(vec2 p){
	vec2 q=p+.55*vec2(stipple(p*1.48),stipple(p*1.71-21.));
	float field=stipple(q)+.23*stipple(q*2.4);
	float w=clamp(.14*length(fwidth(p)),.02,.22);
	return 1.-smoothstep(.082-w,.082+w,abs(field-.622));
}
float blot(vec2 p,vec2 center,vec2 size){
	return 1.-smoothstep(.59,1.09,length((p-center)/size));
}
uniform float gravid=0.;
uniform float phase;
uniform float power;
uniform float steering;
uniform float trail_turn;
uniform float origin;
#ifdef FIN
uniform float flex;
varying vec2 fan;
#endif
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
#ifdef FIN
	separation=fish_relief(VERTEX,NORMAL,false,UV,0.,phase,20.);
#else
	separation=fish_relief(VERTEX,NORMAL,true,vec2(0.),.16+2.8*VERTEX.y*VERTEX.y,phase,16.);
#endif
	pigment=VERTEX.xy;
#ifdef FIN
	fan=VERTEX.xy;
	float display_amount=abs(display_bend);
	// Rotate each caudal ray about the peduncle without lengthening it.
	if(flex==0. && display_amount>0.){
		float a=atan(fan.y,max(.001,-fan.x))*.31*display_amount*smoothstep(0.,.34,UV.x);
		VERTEX.xy=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*fan;
	}else if(flex>0. && fan.y>0.){
		VERTEX.y+=display_amount*UV.x*.087;
	}
	float reach=UV.x*flex;
	float lag=phase*.34-reach*7.35-UV.y*1.36+VERTEX.z*9.;
	float drift=reach*UV.x*(.62+power*.48);
	VERTEX.z+=drift*(.21*sin(lag)+.063*sin(1.61*lag)-.21*trail_turn);
	VERTEX.y+=drift*(.118*cos(lag)+.054*sin(lag*1.82+UV.y));
	VERTEX.x+=drift*.045*sin(lag+.91);
#endif
	float x = VERTEX.x + origin;
	float belly=gravid*(1.-smoothstep(.08,.38,abs(x-.02)))*(1.-smoothstep(-.17,.035,VERTEX.y));
	VERTEX.y-=.119*belly;
	VERTEX.z*=1.+.46*belly;
	float u = clamp((0.12-x)/0.59,0.,1.);
	float r = max(0.,-x-0.47);
	float wave = phase-1.32*u-4.28*r;
#ifdef FIN
	if(flex==0.){
		float reach_tail=length(fan);
		float hem=reach_tail*reach_tail;
		float flutter=.59*phase-6.7*reach_tail+fan.y*5.2;
		wave+=fan.y*r*2.8;
		VERTEX.z+=hem*(.18*sin(flutter)+.065*sin(1.7*flutter+fan.y*8.)-.26*trail_turn);
		VERTEX.y+=hem*(.102*cos(flutter)-.15*fan.y*abs(trail_turn));
		VERTEX.x+=hem*.079*sin(flutter+fan.y*6.);
	}
#endif
	float amp = power*(0.145*u*u+0.34*r);
	float curve=clamp((.24-x)/.71,0.,1.);
	VERTEX.z+=display_bend*(.106*sin(curve*5.4)*curve+.37*r+.043*sin(phase*3.6-curve*2.)*(curve+r));
	VERTEX.z += amp*sin(wave)-mix(steering,trail_turn,smoothstep(.0,.52,r))*(0.075*u*u+0.24*r);
	VERTEX.x += amp*0.37*sin(wave)*sin(wave);
	VERTEX.y += r*0.052*sin(wave+VERTEX.y*5.);
}
