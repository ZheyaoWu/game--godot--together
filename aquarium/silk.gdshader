shader_type spatial;
render_mode cull_disabled;
#define FIN
#include "swim.gdshaderinc"
uniform bool grass=false;
void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a;
	float ray=flex>0. ? UV.y*13. : 0.;
	if(flex>0.){
		float line=pow(abs(cos(ray*3.14159)),12.);
		ALBEDO=mix(ALBEDO,vec3(.88,.95,1.),.28*line);
		ALPHA+=.21*line*(1.-smoothstep(.8,1.,UV.x));
	}
	if(flex==0. && dot(fan,fan)>.0001){
		float a=atan(fan.y,-fan.x);
		float r=length(fan);
		float lines=pow(abs(cos(a*79.+r*2.)),14.);
		if(grass){
			vec2 p=fan*vec2(22.,29.);
			p.y+=sin(p.x*1.65)*.61;
			p+=.24*sin(p.yx*1.32+cos(p*.64));
			vec2 cell=floor(p);
			float h=fract(sin(dot(cell,vec2(75.31,19.57)))*1245.2);
			float spot=1.-smoothstep(.12+h*.23,.22+h*.24,length(fract(p)-.5+.25*(h-.5)));
			ALBEDO=mix(ALBEDO,vec3(.006,.028,.09),spot*smoothstep(.05,.23,r));
		}
		ALBEDO+=.14*lines;
		ALPHA*=.82+.18*lines;
	}
	ROUGHNESS=.43;
}
