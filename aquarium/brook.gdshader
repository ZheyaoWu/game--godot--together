shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform bool yellow=false;
uniform vec3 watershed_tint = vec3(-1.);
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
	float glint=.68*smoothstep(2.23,3.36,rip+broken*.72);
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
		vec3 sight=normalize(p-CAMERA_POSITION_WORLD);
		float path=dot(normalize(sight.xz+vec2(.00001)),normalize(vec2(.49,-.93)));
		float deep=smoothstep(.06,2.76,-shore);
		float ripples=.54+.24*rip+.11*fine;
		vec3 silt=mix(vec3(.44,.215,.061),vec3(.149,.075,.023),deep);
		vec3 heavens=mix(vec3(.185,.311,.395),vec3(.93,.476,.18),smoothstep(.78,1.,path));
		float banks=smoothstep(.06,1.56,-shore+.106*rip);
		ALBEDO=mix(silt,heavens,clamp(.13+.79*edge+.05*broken+.029*fine,0.,1.))*(.59+.41*banks);
		float spark=pow(max(0.,path),54.)*smoothstep(.62,1.25,ripples+.12*broken)*smoothstep(.015,.26,edge);
		ALBEDO+=vec3(1.,.64,.244)*(spark*1.63+.13*film+.22*glint)+.36*foam;
		ALPHA=clamp(.34+.43*deep+.29*edge+.22*spark,.31,.97);
	}
	if(!yellow){
		float channel=smoothstep(.18,2.3,-shore);
		vec3 canopy=mountain?vec3(.037,.19,.158):vec3(.054,.044,.011);
		float cover=clamp(.34+.19*broken+.13*rip+.15*cos(.8*p.x+.47*p.z),.0,.84);
		ALBEDO=mix(ALBEDO,canopy,channel*(.21+.46*cover));
		ALPHA=clamp(ALPHA+channel*(mountain?.08:.19),.22,.98);
	}
	if(watershed_tint.x>=0.) ALBEDO=mix(ALBEDO,watershed_tint*(.56+.19*rip),.28);
	if(CAMERA_POSITION_WORLD.y<.015){
		float sub=smoothstep(-.015,.072,-CAMERA_POSITION_WORLD.y);
		vec3 under=mix(vec3(.035,.23,.215),vec3(.38,.78,.70),leaves);
		if(yellow) under=mix(vec3(.22,.127,.05),vec3(.68,.49,.23),leaves);
		ALBEDO=mix(ALBEDO,under+glint*.43+film*.09,sub);
		ALPHA=mix(ALPHA,.46+smoothstep(.43,.84,1.-facing)*.53,sub);
	}
}
