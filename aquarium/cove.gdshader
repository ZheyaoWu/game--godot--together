shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 half_span;
uniform vec3 plaster:source_color;
uniform float corner;
uniform bool bronze;
varying vec2 pos;
void vertex(){
	pos=VERTEX.xz;
}
void fragment(){
	vec2 d=abs(pos)-half_span+corner;
	float inset=corner-length(max(d,vec2(0.)))-min(max(d.x,d.y),0.);
	float falloff=max(0.,inset-2.18);
	vec3 base=plaster*(.28+.057*cos(pos.y*.11)+.065*cos(pos.x*.16)+.19*exp(-.2*length(pos)));
	base*=.85+.15*smoothstep(0.,.63,falloff);
	if(bronze){
		vec2 k=pos*3.2;
		float wave=sin(k.x+1.6*sin(k.y))+cos(1.6*k.y+sin(k.x*.7))+sin(dot(k,vec2(2.,1.5)))*.37;
		float rim=abs(length(pos*vec2(.8,1.))+.39*wave-5.6);
		base+=vec3(.55,.31,.12)*exp(-rim*3.)*(.58+.42*cos(wave*6.));
	}
	vec3 bounce=vec3(1.,.59,.235)*(1.24*exp(-falloff*1.81)+.22*exp(-falloff*.42));
	ALBEDO=mix(COLOR.rgb*(.42+.49*exp(-abs(inset-2.)*4.)),base+bounce,COLOR.a);
}
