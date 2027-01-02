shader_type spatial;
render_mode cull_disabled;
uniform bool throw_rug=false;
uniform bool flax=false;
uniform vec4 dye:source_color;
varying vec3 local;
void vertex(){local=VERTEX;}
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

void fragment(){
	vec2 p=UV*147.;
	float aa=1.-smoothstep(.7,4.,length(fwidth(p)));
	float nap=grain(UV*17.)-.5;
	float yarn=sin(p.x)*sin(p.y)+.33*sin(p.x*2.1+1.7*p.y);
	float t=abs(COLOR.r*2.-1.);
	float hem=t-.78;
	float blur=max(.012,fwidth(t));
	float thread=1.-smoothstep(.0,.019+blur,abs(hem));
	float edge=1.-smoothstep(.014,.064+blur,abs(hem));
	float folds=(COLOR.b-.5)*.15;
	float angle=1.-abs(dot(NORMAL,VIEW));
	float pile=grain(UV*vec2(2.1,4.3));
	float floss=.84+.103*COLOR.g+folds+.10*nap+.088*aa*yarn;
	ALBEDO=dye.rgb*floss*(.735+.265*smoothstep(-.58,.38,local.y))*(1.-.52*edge+.35*thread);
	if(!flax && !throw_rug){
		ALBEDO*=.924+.14*pile;
		ALBEDO+=vec3(.061,.058,.052)*pow(clamp(angle,0.,1.),2.8);
	}
	if(flax){
		float x=abs(local.x);
		float stripe=1.-smoothstep(.014,.027,abs(x-.58));
		stripe+=1.-smoothstep(.008,.017,abs(x-.51));
		vec2 d=abs(local.xy);
		float key=max(abs(d.x-.81),abs(d.y-.81));
		float piping=1.-smoothstep(.018,.043+blur,abs(key-.187));
		float motif=1.-smoothstep(.018,.04+blur,abs(d.x+d.y-.59));
		ALBEDO=mix(ALBEDO,vec3(.72,.54,.31)*floss,.67*max(motif,max(piping,.29*stripe)));
	}
	if(throw_rug){
		vec2 fibre=UV*vec2(417.,731.);
		float cord=sin(fibre.x)*sin(fibre.y+sin(fibre.x));
		float resolve=1.-smoothstep(.7,4.8,length(fwidth(fibre)));
		float border=1.-smoothstep(.019,.024,abs(UV.y-.916));
		border+=1.-smoothstep(.003,.008,abs(UV.y-.867));
		border+=1.-smoothstep(.006,.011,abs(UV.y-.963));
		ALBEDO=mix(dye.rgb,vec3(.16,.097,.061),.83*border);
		ALBEDO*=.91+.14*nap+.23*cord*resolve;
	}
	ROUGHNESS=.91;
	SPECULAR=.19;
	RIM=.039;
	RIM_TINT=.74;
}
