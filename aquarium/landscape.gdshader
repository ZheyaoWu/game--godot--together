shader_type spatial;
render_mode unshaded,cull_disabled;
#include "ground_detail.gdshaderinc"
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
uniform float distance_scale=1.;
uniform bool meadow=false;
uniform bool grove=false;
uniform bool terrain=false;
uniform vec4 deck=vec4(0.);
uniform bool forest=false;
varying vec3 tint;
varying float leaf;
float rand2(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1031,.11369,.13787));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float grain(vec2 u){
	vec2 id=floor(u), r=fract(u);
	r=r*r*(3.-2.*r);
	return mix(mix(rand2(id),rand2(id+vec2(1,0)),r.x),mix(rand2(id+vec2(0,1)),rand2(id+vec2(1)),r.x),r.y);
}

varying vec3 p;
varying vec3 n;
void vertex(){
	leaf=INSTANCE_CUSTOM.a;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=terrain ? COLOR.rgb : INSTANCE_CUSTOM.rgb;
	if(grove && INSTANCE_CUSTOM.a>.5){
		tint*=COLOR.rgb;
		n=normalize(n*sign(n.y+.001)+vec3(0.,.57,0.));
	}
	if(!terrain && INSTANCE_CUSTOM.a>.5){
		float wind=sin(p.z*.5+TIME*1.4)+.38*cos(p.x+TIME*2.);
		if(grove || forest || meadow) VERTEX.x+=wind*(VERTEX.y+.3)*(grove?.018:.063);
	}
}
void fragment(){
	float dist=length(VERTEX)*distance_scale;
	float sun=clamp(dot(normalize(n),normalize(vec3(.43,.81,-.36))),0.,1.);
	vec2 land=p.xz+vec2(.34,.57)*p.y;
	float shade=grain(land*.118)*.64+grain(land*.37)*.36;
	float patch=smoothstep(.23,.71,shade);
	vec3 col=tint*(.27+.66*sun+.31*patch);
	if(terrain){
		if(all(lessThan(abs(p.xz-deck.xy),deck.zw))) discard;
		float grass=grain(p.xz*3.2)+.47*grain(p.xz*9.);
		float light=smoothstep(.23,.72,grain(p.xz*.037));
		col*=.49+.42*grass+.42*light;
		col=mix(col,col*vec3(.67,.95,1.13),.36*patch);
		vec2 stalk=vec2(p.x+.36*p.z,p.z-.24*p.x);
		float tuft=grit_layer(stalk*vec2(13.,3.1));
		float stem=grit_layer(stalk*vec2(39.,7.4));
		col*=1.+.56*tuft+.53*stem+.23*grit_layer(p.xz*29.);
		col=litter(col,p.xz*1.8,.18,vec3(.25,.24,.054),true);
		col*=1.-.19*rain;
	}else if(grove && leaf>.5){
		float back=pow(max(0.,1.-abs(dot(normalize(n),normalize(CAMERA_POSITION_WORLD-p)))),3.);
		float vein=(1.-smoothstep(.025,.09,abs(UV.x)))*step(.001,UV.y);
		float thin=smoothstep(.57,.93,abs(UV.x));
		float detail=1.-smoothstep(.07,.47,fwidth(UV.x));
		float mottled=grain(land*2.6);
		float gaps=smoothstep(.42,.68,shade*.67+.33*mottled);
		col*=.31+.56*patch+.17*back+.52*gaps;
		col*=1.+detail*(.28*vein+.23*thin);
		col+=vec3(.053,.066,.006)*gaps*sun*sun;
		col+=tint*vec3(.3,.22,.064)*sun*patch;
	}else if(grove){
		float grainline=grain(vec2(47.*(p.x+p.z)+grain(p.xy*7.)*2.,p.y*3.));
		col*=.44+.39*grainline+.25*patch;
	}else if(meadow || forest){
		col*=.47+.62*patch;
	}
	if(forest) col*=.82+.43*patch;
	col*=mix(vec3(.042,.083,.19),vec3(1.02,.984,.87),day);
	col*=mix(vec3(1.),vec3(1.38,.76,.47),gold);
	vec3 mist=mix(vec3(.023,.045,.104),vec3(.465,.61,.74),day);
	mist=mix(mist,vec3(.91,.474,.24),gold);
	float haze=1.-exp(-pow(max(0.,dist-8.-max(0.,CAMERA_POSITION_WORLD.z+6.))*(forest?.0041:.00262),1.61));
	ALBEDO=mix(col,mist,min(.96,haze+rain*.18+quiet*.027))*(1.-.21*quiet);
}
