shader_type spatial;
render_mode cull_disabled;
uniform int variety=-1;

instance uniform float wind=0.;
instance uniform float offset=0.;
void vertex(){
	if(variety>=0 && wind>0.){
		// Continuous displacement at leaf / stalk junctions, fixed roots.
		float h=clamp(abs(VERTEX.y)*(variety>=7 && variety<10 ? .18 : .32),0.,1.);
		float wave=TIME*1.49+offset+dot(MODEL_MATRIX[3].xz,vec2(.37,.23))+.51*VERTEX.x+.29*VERTEX.z;
		float gust=.72+.28*sin(.49*TIME+offset);
		float blade=abs(UV.x)<=1. ? UV.y*UV.y : 0.;
		float bend=(.155*h*h+.043*blade)*wind*gust;
		VERTEX.x+=bend*(sin(wave)+.29*sin(wave*2.27+VERTEX.y));
		VERTEX.z+=bend*.55*cos(wave*.81);
		VERTEX.y+=wind*blade*.027*sin(wave*2.4+VERTEX.z);
	}
}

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
		float vein=1.-smoothstep(.012,.052+fwidth(UV.x)*.45,u);
		float band=t*38.+.64*sin(11.*t)+.26*sin(UV.x*6.+24.*t)+.11*sin(u*11.+t*81.);
		float fleck=.5+.5*sin(102.*UV.x+sin(13.*t+u));
		if(variety==0){
			float pixel=fwidth(band);
			float stripes=.44*sin(band*5.)*(1.-smoothstep(.24,.64,pixel))
				+.28*cos(band*11.)*(1.-smoothstep(.12,.29,pixel))
				+.19*sin(band*23.)*(1.-smoothstep(.052,.14,pixel));
			c=mix(c,vec3(.19,.395,.149),smoothstep(-.22,.78,stripes)*.58);
			float edge=smoothstep(.79+.064*sin(t*16.+UV.x),.92,u);
			c=mix(c,vec3(.74,.70,.13)*(.42+.44*t),edge);
			c+=vec3(.038,.081,.031)*vein+.014*fleck;
		}else if(variety==1){
			float feather=smoothstep(-.67,.65,cos(44.*t-8.*u+1.6*u*u));
			c=mix(c,vec3(.27,.49,.135),.76*feather*(1.-smoothstep(.69,.95,u)));
			c=mix(c,vec3(.75,.41,.2),vein*.72);
		}else if(variety>=7){
			float rib=pow(.5+.5*cos(66.*t-10.*u),9.);
			c*=.91+.10*rib+.05*fleck;
			if(variety==7 && u>.66 && abs(sin(19.*t+UV.x*1.3))<.105*(u-.66)*3.) discard;
			if(variety==10) c=mix(c,vec3(.86,.81,.31),smoothstep(.61,.85,u));
			if(variety==11) c+=vec3(.13,.105,.14)*smoothstep(.33,.65,sin(14.*t-6.*u)+.49*fleck);
			if(variety==12) c=mix(c,vec3(.52,.66,.49),.74*smoothstep(1.18,1.61,sin(16.*t+11.*u)+cos(17.*u-8.*t)+.36*fleck));
			c=mix(c,variety==9 ? vec3(.66,.28,.109) : vec3(.44,.67,.23),vein*.66);
		}else if(variety>=4){
			float ribs=t*(variety==6 ? 28. : 6.)-u*(1.23-.59*t)+.056*sin(13.*t+UV.x);
			if(variety==4){
				float cut=abs(fract(ribs+.46)-.5);
				float slit=smoothstep(.37+.16*sin(17.*t),1.,u);
				if(t>.13 && t<.9 && cut<.127*sqrt(slit)) discard;
				vec2 hole=vec2((u-.30-.045*sin(t*21.))*12.,(fract(ribs+.43)-.5)*3.9);
				if(t>.2 && t<.69 && length(hole)<.88) discard;
			}
			float rib=1.-smoothstep(.015,.074,abs(fract(ribs)-.5));
			c*=.95+.08*sin(6.283*ribs)+.02*fleck;
			c=mix(c,vec3(.47,.63,.17),vein*.71+rib*(1.-u)*.27);
			c+=.025*smoothstep(.91,1.,u);
		}else{
			float pale=sin(10.*UV.x+cos(11.*t))+cos(13.*t-7.*u)+.31*fleck;
			c=mix(c,vec3(.66,.77,.24),.84*smoothstep(.86,1.34,pale));
			c+=vec3(.12,.16,.045)*vein;
		}
		// Secondary veins follow the leaf fold and fade before they alias.
		float branch=9.*t-1.46*u+.31*u*u+.062*sin(17.*t+4.*UV.x);
		float footprint=fwidth(branch);
		float veinlet=(1.-smoothstep(.012,.052+footprint,abs(fract(branch)-.5)))*(1.-smoothstep(.12,.48,footprint));
		if(variety!=0) c+=vec3(.057,.096,.028)*veinlet*(1.-u);
		ROUGHNESS=.56+.16*u;
		SPECULAR=.21;
		c*=mix(vec3(.54,.63,.52),vec3(.82,.88,.69),t);
		EMISSION=c*.023;
		BACKLIGHT=c*.38;
	}else{
		ROUGHNESS=.83;
	}
	ALBEDO=c;
}
