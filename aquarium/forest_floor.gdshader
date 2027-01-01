shader_type spatial;
render_mode unshaded,cull_disabled;
#include "ground_detail.gdshaderinc"
uniform bool rock=false;
uniform vec4 deck=vec4(0.);
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
varying vec3 p;
varying vec3 n;
float hash2(vec2 v){
	vec3 q=fract(v.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float mottling(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
void vertex(){
	p=VERTEX;

	n=NORMAL;
}
void fragment(){
	vec2 q=p.xz;
	if(all(lessThan(abs((MODEL_MATRIX*vec4(p,1.)).xz-deck.xy),deck.zw))) discard;
	float dist=length(VERTEX);
	float medium=mottling(q*2.6);
	float grain=mottling(q*18.);
	float fine=mix(mottling(q*77.),.5,smoothstep(.006,.039,length(fwidth(q))));
	float dap=mottling(q*.72+vec2(.081*sin(TIME*.62+q.x),.091*cos(TIME*.43+q.y)));
	float sun=smoothstep(.41,.68,dap+.23*(medium-.5));
	float radius=1.9*mottling(q*.35);
	vec3 surface;
	if(rock){
		float strata=mottling(vec2(p.x*3.+p.z,p.z*11.+p.y*41.)+medium);
		float crack=1.-smoothstep(.016,.048,abs(medium-.45+.12*(grain-.5)));
		float moss=smoothstep(.48,.77,medium+.21*(grain-.5)+.19*(fine-.5)+.23*smoothstep(.59,1.59,radius));
		surface=COLOR.rgb*(.59+.33*strata+.22*grain+.19*fine-.26*crack);
		surface=mix(surface,vec3(.084,.155,.029)*(.36+.76*fine+.49*grain),moss);
		surface*=.46+.57*max(0.,dot(normalize(n),vec3(.44,.85,.25)));
	}else{
		float moss=mottling(q*.165)+.23*(medium-.5)+.19*(grain-.5);
		surface=mix(vec3(.13,.079,.034),vec3(.108,.202,.042),smoothstep(.13,.52,moss));
		surface*=.47+.47*medium+.38*grain+.27*fine;
		surface*=1.+.47*grit_layer(q*8.)+.54*grit_layer(q*31.);
		surface=litter(surface,q*1.36,.32,vec3(.33,.151,.032),true);
		surface=litter(surface,vec2(q.y,-q.x)*2.88,.26,vec3(.22,.243,.041),true);
		surface*=1.-.29*rain;
	}
	surface*=.76+.77*sun+.23*dap;
	if(!rock) surface=mix(surface,vec3(.061,.133,.061)*(.67+.48*dap),smoothstep(58.,159.,dist));
	surface+=vec3(.069,.065,.024)*sun*sun;
	surface*=mix(vec3(.068,.135,.29),vec3(1.,.98,.88),day);
	surface+=gold*vec3(.21,.08,.022)*sun;
	vec3 mist=mix(vec3(.041,.094,.19),vec3(.37,.64,.59),day);
	ALBEDO=mix(surface,mist,.51*smoothstep(71.,331.,dist)+rain*.12)*(1.-.32*quiet);
}
