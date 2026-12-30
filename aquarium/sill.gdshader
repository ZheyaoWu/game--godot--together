shader_type spatial;
render_mode cull_disabled;
uniform int variety=-1;

void fragment(){
	vec3 c=COLOR.rgb;
	float u=abs(UV.x);
	float t=UV.y;
	if(variety<0){
		// Fine throwing lines under a satin glaze.
		c*=1.+.014*cos(194.*t+sin(UV.x*8.));
		ROUGHNESS=.55;
		SPECULAR=.25;
	}else if(u<=1.){
		float vein=1.-smoothstep(.012,.059,u);
		float band=t*38.+.64*sin(11.*t)+.26*sin(UV.x*6.+24.*t)+.11*sin(u*11.+t*81.);
		float fleck=.5+.5*sin(102.*UV.x+sin(13.*t+u));
		if(variety==0){
			float stripes=.44*sin(band*5.)+.28*cos(band*11.)+.19*sin(band*23.);
			c=mix(c,vec3(.19,.395,.149),smoothstep(-.22,.78,stripes)*.58);
			float edge=smoothstep(.79+.064*sin(t*16.+UV.x),.92,u);
			c=mix(c,vec3(.74,.70,.13)*(.42+.44*t),edge);
			c+=vec3(.038,.081,.031)*vein+.014*fleck;
		}else if(variety==1){
			float feather=smoothstep(-.67,.65,cos(44.*t-8.*u+1.6*u*u));
			c=mix(c,vec3(.27,.49,.135),.76*feather*(1.-smoothstep(.69,.95,u)));
			c=mix(c,vec3(.75,.41,.2),vein*.72);
		}else{
			float pale=sin(10.*UV.x+cos(11.*t))+cos(13.*t-7.*u)+.31*fleck;
			c=mix(c,vec3(.66,.77,.24),.84*smoothstep(.86,1.34,pale));
			c+=vec3(.12,.16,.045)*vein;
		}
		ROUGHNESS=.56+.14*u;
		SPECULAR=.21;
		EMISSION=c*.105;
		BACKLIGHT=c*.38;
	}else{
		ROUGHNESS=.83;
	}
	ALBEDO=c;
}
