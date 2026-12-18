uniform float gravid=0.;
uniform float phase;
uniform float power;
uniform float steering;
uniform float origin;
#ifdef FIN
uniform float flex;
#endif
void vertex(){
#ifdef FIN
	float lag=phase*.69-UV.x*flex*5.;
	VERTEX.z+=flex*UV.x*UV.x*.14*sin(lag);
	VERTEX.y+=flex*UV.x*UV.x*.09*cos(lag);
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
