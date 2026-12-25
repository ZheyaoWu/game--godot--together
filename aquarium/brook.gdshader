shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform bool yellow=false;
uniform bool mountain=false;
varying vec3 p;
varying float shore;
void vertex(){
	p=VERTEX;
	shore=CUSTOM0.x;
	VERTEX.y+=.014*sin(p.x*7.+p.z*2.+TIME*2.5)+.009*sin(p.z*8.-TIME*3.);
}
vec2 glints(vec2 q){
	float rip=sin(q.y*17.+q.x*4.+sin(q.x*8.-TIME))+sin(q.y*22.-q.x*3.5+2.*cos(q.y*2.4));
	float broken=sin(q.x*5.3+1.7*cos(q.y*4.))+cos(q.x*1.8-q.y*6.7+sin(q.y*12.));
	return vec2(rip,broken);
}
void fragment(){
	float cycle=fract(TIME*.53);
	float offset=fract(cycle+.5);
	vec2 a=glints(p.xz-UV2*(cycle-.5)*1.45);
	vec2 b=glints(p.xz-UV2*(offset-.5)*1.45);
	vec2 wave=mix(a,b,abs(2.*cycle-1.));
	float rip=wave.x;
	float broken=wave.y;
	float glint=smoothstep(2.53,3.18,rip+broken*.72);
	float fine=sin(39.*p.x+11.*p.z+rip+TIME*2.6)+cos(29.*p.z+broken-TIME*2.3);
	vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.044*rip+.014*fine,0.,.06*broken-.015*fine));
	float facing=abs(dot(normalize(VIEW),n));
	float edge=pow(1.-clamp(facing,0.,1.),2.4);
	float film=smoothstep(1.53,1.9,rip+.17*broken);
	float leaves=.5+.21*sin(p.x*2.+p.z*.55+rip*.3)+.24*cos(p.x*.91+p.z*.6+1.2*rip);
	vec3 color=mix(vec3(.042,.065,.026),vec3(.22,.149,.047),leaves);
	if(mountain) color=mix(vec3(.023,.19,.18),vec3(.095,.44,.39),leaves);
	if(yellow) color=mix(vec3(.22,.116,.038),vec3(.59,.37,.12),leaves);
	ALBEDO=mix(color,vec3(.3,.59,.69),edge)+glint*vec3(.86,.87,.6);
	ALBEDO+=vec3(.23,.35,.38)*film;
	ALPHA=clamp((mountain?.28:.39)+.045*broken+edge*.52+.14*film+glint*.53,.2,.94);
	if(yellow){ ALBEDO=mix(color,vec3(.76,.52,.24),edge*.63)+glint*.55+film*.1; ALPHA=max(.52,ALPHA); }
	float surf=1.-smoothstep(.018,.128,abs(shore+.021*rip+.008*fine));
	float foam=surf*smoothstep(.55,1.72,fine+rip*.64);
	vec3 sky=mix(vec3(.12,.36,.49),vec3(.81,.93,.98),smoothstep(.32,1.3,broken+.14*fine));
	ALBEDO=mix(ALBEDO,sky,.54*edge)+.63*foam;
	ALPHA=min(.96,ALPHA+.32*foam);
	if(yellow){
		ALBEDO=mix(ALBEDO,vec3(.45,.30,.123),.32);
		ALPHA=max(ALPHA,.54+.22*smoothstep(.1,2.4,-shore));
	}
	if(CAMERA_POSITION_WORLD.y<.015){
		float sub=smoothstep(-.015,.072,-CAMERA_POSITION_WORLD.y);
		vec3 under=mix(vec3(.035,.23,.215),vec3(.38,.78,.70),leaves);
		if(yellow) under=mix(vec3(.22,.127,.05),vec3(.68,.49,.23),leaves);
		ALBEDO=mix(ALBEDO,under+glint*.43+film*.09,sub);
		ALPHA=mix(ALPHA,.46+smoothstep(.43,.84,1.-facing)*.53,sub);
	}
}
