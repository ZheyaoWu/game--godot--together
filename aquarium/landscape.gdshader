shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
uniform float distance_scale=1.;
uniform bool grove=false;
uniform bool terrain=false;
uniform bool forest=false;
varying vec3 tint;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=terrain ? COLOR.rgb : INSTANCE_CUSTOM.rgb;
	if(grove && INSTANCE_CUSTOM.a>.5){
		tint*=COLOR.rgb;
		n=normalize(n*sign(n.y+.001)+vec3(0.,.57,0.));
	}
	if(!terrain && INSTANCE_CUSTOM.a>.5){
		float wind=sin(p.z*.5+TIME*1.4)+.38*cos(p.x+TIME*2.);
		VERTEX.x+=wind*(VERTEX.y+.3)*(grove?.029:.075);
	}
}
void fragment(){
	float sun=clamp(dot(normalize(n),vec3(.52,.77,.34)),0.,1.);
	float patch=sin(.19*p.z+sin(.3*p.x))+sin(.44*p.x+.22*p.z);
	vec3 col=tint*(.55+.63*sun+.064*patch);
	if(terrain){
		float stroke=sin(p.x*5.3+p.z*3.6+patch*7.)*cos(p.z*1.7-p.x*2.8+sin(p.z*3.1));
		col*=.93+.035*stroke*(1.-smoothstep(18.,90.,length(VERTEX)));
	}
	if(forest) col*=.59+.31*smoothstep(-1.,1.,patch);
	col*=mix(vec3(.055,.11,.27),vec3(1.,.99,.91),day);
	col+=gold*vec3(.31,.112,.031)*sun;
	vec3 mist=mix(vec3(.038,.072,.159),vec3(.67,.83,.94),day);
	mist=mix(mist,vec3(1.,.51,.29),gold);
	float haze=smoothstep(10.,forest?82.:420.,length(VERTEX)*distance_scale);
	ALBEDO=mix(col,mist,min(.91,.89*haze+rain*.22+quiet*.1))*(1.-.26*quiet);
}
