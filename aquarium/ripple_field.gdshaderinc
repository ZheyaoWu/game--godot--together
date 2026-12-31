// Tank coordinates for the mesh; metre dimensions for gravity-wave timing.
uniform vec3 basin=vec3(.2,.16,.14);
uniform vec4 jet=vec4(0.,0.,0.,1.);
uniform float flow=0.;
uniform float outlet_y=3.13;
uniform float water_y=3.74;
uniform vec3 led_start=vec3(-3.,4.2,-1.32);
uniform vec3 led_end=vec3(3.,4.2,-1.32);
uniform vec3 lamp_rgb=vec3(0.);
uniform float daylight=1.;

float omega(float k,float depth){
	return sqrt(9.81*k*tanh(k*depth));
}

float surface_height(vec2 p,float t){
	vec2 uv=p/vec2(8.32,2.96)+.5;
	vec2 k=3.141593/basin.xz;
	float h=max(.005,(water_y-.14)*basin.y/3.9);
	float clock=t*.36;
	// The first three standing modes have zero cross-wall velocity.
	vec2 a=uv*3.141593;
	float long_wave=cos(a.x)*sin(omega(k.x,h)*clock);
	float cross_wave=cos(a.y)*sin(omega(k.y,h)*clock+1.21);
	float mixed=cos(2.*a.x)*cos(a.y)*sin(omega(length(vec2(2.*k.x,k.y)),h)*clock+.45);
	float swell=.53*long_wave+.31*cross_wave+.16*mixed;
	float power=min(2.,sqrt(flow))*(1.-.49*smoothstep(.05,1.2,water_y-outlet_y));
	float wave=(.015+.019*power)*swell;
	// Surface tension and gravity both contribute to short travelling ripples.
	vec2 m=(uv-.5)*basin.xz;
	float k1=6.283185/max(.037,.046*sqrt(basin.x/.2));
	float tick=clock*sqrt((9.81*k1+.000073*k1*k1*k1)*tanh(k1*h));
	float ruffle=sin(dot(m,vec2(.91,.41))*k1-tick+.47*sin(11.*m.y+clock));
	ruffle+=.53*cos(dot(m,vec2(-.36,.93))*k1*1.54-tick*1.27);
	wave+=ruffle*(.0019+.0027*power);
	if(flow>0.){
		// A fan leaving the return pipe, with a weaker reflected packet.
		vec2 d=(p-jet.xy)*basin.xz/vec2(8.32,2.96);
		float travel=length(d)+.0015*sin(37.*d.x+TIME*.94)*sin(54.*d.y-TIME);
		float axis=dot(d,jet.zw);
		float follow=axis/max(.003,travel);
		float wavelength=.097*pow(basin.x/.2,.39);
		float k0=6.283185/wavelength;
		float phase=k0*travel-omega(k0,h)*clock;
		float phase2=1.38*k0*travel-omega(1.38*k0,h)*clock+1.7;
		float spread=.18+.82*smoothstep(-.44,.96,follow);
		float fall=exp(-travel/(.21*sqrt(basin.x/.2)));
		float packet=.68*sin(phase)+.32*sin(phase2+.9*follow);
		wave+=.047*power*packet*spread*fall;
		float wall=dot(.5*basin.xz,abs(jet.zw))-dot(p*basin.xz/vec2(8.32,2.96),jet.zw);
		wave+=.008*power*sin(phase+2.*wall*k0)*fall*exp(-wall*5.);
	}
	return wave;
}
