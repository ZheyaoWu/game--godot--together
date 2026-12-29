shader_type canvas_item;
#include "vista.gdshaderinc"
void fragment(){
	vec3 c=landscape(vec2((UV.x-.5)*16.,6.6-UV.y*7.));
	if(vista==0){
		// A miniature of the mill on the ridge, in the same 2D style as the other cards.
		vec2 p=vec2(UV.x*4.61,UV.y);
		float ridge=.38+.07*cos(p.x*4.)+.038*sin(p.x*9.);
		c=mix(c,vec3(.25,.46,.55),smoothstep(ridge,ridge+.025,p.y));
		float hill=.56+.051*sin(3.*p.x);
		c=mix(c,mix(vec3(.48,.7,.14),vec3(.084,.31,.092),p.y),smoothstep(hill,hill+.02,p.y));
		vec2 m=p-vec2(1.27,.32);
		if(m.y>-.078 && m.y<.243 && abs(m.x)<.075+.18*m.y) c=vec3(1.,.89,.61);
		if(m.y<.0 && abs(m.x)<.111+m.y*.86) c=vec3(.68,.145,.043);
		float a=TIME*.34;
		m=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*m;
		float blade=min(abs(m.x),abs(m.y));
		if(blade<.029 && length(m)<.211) c=blade<.013?vec3(.22,.098,.069):vec3(1.,.89,.69);
		vec2 tufts=p*vec2(23.,31.);
		if(p.y>.68 && rnd(floor(tufts))>.86 && length(fract(tufts)-.5)<.36) c=vec3(1.,.78,.46);
	}
	COLOR=vec4(pow(max(c,vec3(0.)),vec3(.455)),1.);
}
