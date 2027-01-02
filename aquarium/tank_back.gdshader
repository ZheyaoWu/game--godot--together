shader_type spatial;
render_mode unshaded;
uniform bool blue=false;
uniform float daylight=1.;
uniform float yellow=0.;
uniform float murk = 0.0;
void fragment(){
	float p=UV.x*40.0+UV.y*7.0+sin(TIME*.55+UV.x*17.0);
	float rays=pow(.5+.5*sin(p+sin(p*2.3)),5.0);
	ALBEDO=mix(vec3(.092,.42,.34),vec3(.006,.062,.08),UV.y)+vec3(.13,.16,.082)*rays*(1.0-UV.y);
	ALBEDO*=.72+.28*cos((UV.x-.5)*4.8);
	if(blue){
		float sky=pow(1.-UV.y,1.8)*(.68+.32*cos((UV.x-.5)*5.));
		ALBEDO=mix(vec3(.002,.012,.019),vec3(.065,.252,.38),sky);
		float sheen=pow(max(0.,sin(9.*UV.x+2.4*UV.y+.16*sin(TIME*.37))),8.);
		float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))-.5;
		ALBEDO+=vec3(.012,.021,.028)*(rays+.42*sheen)*sky;
		ALBEDO*=.94+.08*grain+.07*sin(3.14*UV.y);
	}
	ALBEDO=mix(ALBEDO,vec3(.28,.27,.09),murk*.75);
	ALBEDO=mix(ALBEDO,vec3(.64,.38,.035)+.08*rays,1.-pow(1.-yellow,1.65));
	ALBEDO*=mix(vec3(.34,.42,.67),vec3(1.),daylight);
}
