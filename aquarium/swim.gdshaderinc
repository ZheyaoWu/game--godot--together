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
uniform float drift_time;
float tangent_angle(float d){
	float drive=smoothstep(0.,.73,d);
	float drag=smoothstep(.55,1.21,d);
	float beat=phase-d*5.65+.38*sin(drift_time*1.8-d*3.);
	float yaw=power*drive*(.49+.25*drag)*sin(beat);
	yaw-=drive*mix(steering,trail_turn,drag)*(.51+.27*drag);
	return clamp(yaw+display_bend*drive*(.84*sin(7.6*d)+.18*sin(phase*2.7-4.*d)),-1.19,1.19);
}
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
		float a=atan(fan.y,max(.001,-fan.x))*.081*display_amount*smoothstep(0.,.34,UV.x);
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
#ifdef FIN
	if(flex==0.){
		float v=UV.y*2.-1.;
		float t=UV.x;
		float lag=phase-3.15-3.35*t+.61*v+.46*v*v;
		float billow=drift_time*2.5+individual*6.-4.1*t;
		float flap=.55*sin(lag)+.45*sin(billow+v*4.);
		float gather=clamp(.034+.097*power+.083*abs(trail_turn)+.072*flap-.22*display_amount,.0,.38);
		// Fold the two outer lobes aft as the centre takes the load.
		float a=v*gather*smoothstep(.02,.82,t);
		VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
		float free_edge=t*t*length(fan);
		VERTEX.z+=free_edge*(.146*sin(lag+v*3.)+.107*sin(billow+v*6.)+.061*cos(billow*1.7+v*14.)+.16*v*flap-.11*trail_turn);
		VERTEX.y+=free_edge*(.068*flap+.035*cos(v*8.+billow)-.063*v*abs(sin(lag)));
		VERTEX.x+=free_edge*(.038*cos(6.*v+billow)+.063*abs(flap));
	}else{
		VERTEX.z+=reach*UV.x*(.16*sin(phase-3.9*reach-UV.y*2.)+.072*sin(drift_time*3.7+UV.y*11.-reach*7.));
	}
#endif
	// Integrate unit tangents backwards from the rigid gill cover.
	// Identical coordinates across meshes stay welded through a tight turn.
	float d=max(0.,.15-(VERTEX.x+origin));
	vec2 curve=vec2(0.);
	float step_d=d*.16666667;
	for(int i=0;i<6;i++){
		float a=tangent_angle((float(i)+.5)*step_d);
		curve+=vec2(1.-cos(a),sin(a))*step_d;
	}
	float a=tangent_angle(d);
	float twist=.11*smoothstep(.08,.72,d)*sin(phase-5.*d-1.2)*power;
	vec2 yz=VERTEX.yz-vec2(.024,0.);
#ifdef FIN
	if(flex==0.) yz.y+=.025;
#endif
	VERTEX.y+=yz.y*(cos(twist)-1.)-yz.x*sin(twist);
	float z=yz.y*cos(twist)+yz.x*sin(twist);
	VERTEX.xz=vec2(VERTEX.x,0.)+curve+vec2(sin(a),cos(a))*z;
	NORMAL.yz=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*NORMAL.yz;
	NORMAL.xz=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*NORMAL.xz;
}
