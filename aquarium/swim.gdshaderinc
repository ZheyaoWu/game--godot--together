uniform int pattern=-1;
uniform vec3 ink;
uniform vec3 accent;
uniform float intensity=1.;
varying vec2 pigment;
float grain_id(vec2 p){
	return fract(sin(dot(p,vec2(75.31,19.57)))*1245.2);
}
float dots(vec2 p,float radius){
	float h=grain_id(floor(p));
	return 1.-smoothstep(radius*.44+h*.1,radius+h*.08,length(fract(p)-.5+.21*(h-.5)));
}
float lace(vec2 p){
	return abs(sin(p.x*2.+sin(p.y*3.))+cos(p.y*2.+sin(p.x*2.2)));
}
uniform float gravid=0.;
uniform float phase;
uniform float power;
uniform float steering;
uniform float origin;
#ifdef FIN
uniform float flex;
varying vec2 fan;
#endif
void vertex(){
	pigment=VERTEX.xy;
#ifdef FIN
	fan=VERTEX.xy;
	float reach=UV.x*flex;
	float lag=phase*.43-reach*6.2-UV.y*.81+VERTEX.z*9.;
	float drift=reach*UV.x*(.62+power*.48);
	VERTEX.z+=drift*(.14*sin(lag)+.046*sin(1.61*lag)-.08*steering);
	VERTEX.y+=drift*(.084*cos(lag)+.034*sin(lag*1.82+UV.y));
	VERTEX.x+=drift*.045*sin(lag+.91);
#endif
	float x = VERTEX.x + origin;
	float belly=gravid*(1.-smoothstep(.08,.38,abs(x-.02)))*(1.-smoothstep(-.17,.035,VERTEX.y));
	VERTEX.y-=.119*belly;
	VERTEX.z*=1.+.46*belly;
	float u = clamp((0.12-x)/0.59,0.,1.);
	float r = max(0.,-x-0.47);
	float wave = phase-1.32*u-3.65*r;
	float amp = power*(0.145*u*u+0.34*r);
	VERTEX.z += amp*sin(wave)-steering*(0.045*u*u+0.16*r);
	VERTEX.x += amp*0.37*sin(wave)*sin(wave);
	VERTEX.y += r*0.052*sin(wave+VERTEX.y*5.);
}
