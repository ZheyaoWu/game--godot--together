shader_type spatial;
render_mode cull_disabled;
uniform int mode;
void fragment(){
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	float detail=1.-smoothstep(.01,.08,length(fwidth(UV)));
	float seed=fract(sin(dot(floor(UV*957.),vec2(13.41,47.11)))*713.1);
	ALBEDO=COLOR.rgb;
	if(mode==0){
		ALBEDO*=.96+.081*seed;
		ROUGHNESS=.61+.14*seed;
		SPECULAR=.21;
		BACKLIGHT=ALBEDO*vec3(.29,.081,.031);
	}else if(mode==1){
		float r=length(UV);
		float a=atan(UV.y,UV.x+.00001);
		vec3 iris=vec3(.129,.061,.026)*(.81+.16*sin(a*49.+r*7.))*(1.-smoothstep(.62,.93,r));
		iris=mix(vec3(.005,.004,.006),iris,smoothstep(.36,.53,r));
		ALBEDO=mix(iris,vec3(.54,.48,.41),smoothstep(.89,1.,r))*(.82-.27*UV.y);
		ROUGHNESS=.23;
		SPECULAR=.33;
		EMISSION=vec3(.76,.88,1.)*(1.-smoothstep(.03,.17,length(UV-vec2(-.23,.31))));
	}else{
		float fibre=sin(UV.x*357.+1.7*sin(UV.y*13.));
		ALBEDO*=.89+.17*fibre*detail+.19*seed;
		ROUGHNESS=.52;
		SPECULAR=.19;
		RIM=.15;
		RIM_TINT=.81;
	}
}
