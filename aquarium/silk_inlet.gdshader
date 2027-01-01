shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
uniform vec3 dusk : source_color;
uniform vec3 bronze : source_color;
uniform float shift;
uniform float leaf;
void fragment(){
	// Three silk panels share one horizon and a single gilded moon.
	vec2 p=vec2((UV.x+leaf)/3.,1.-UV.y);
	float x=p.x+shift;
	float y=p.y;
	vec2 paper=vec2(x,y*.55);
	float fibre=field(paper*vec2(133.,332.))-.5;
	float mist=.34*field(paper*3.)+.31*field(paper*7.);
	vec3 sky=mix(vec3(.88,.59,.32),dusk,clamp(y*.9+mist*.36,0.,1.));
	float sun=length((p-vec2(.724,.692))*vec2(2.,1.));
	sky=mix(sky,vec3(1.64,1.13,.61),1.-smoothstep(.118,.122,sun));
	vec3 dye=sky;
	for(int j=0;j<4;j++){
		float t=float(j);
		float v=x*6.+t*18.;
		float hill=.53-.097*t+.086*cos(v)+.126*field(vec2(v*1.45,9.))+ .048*field(vec2(v*5.,7.))+.023*field(vec2(v*18.,1.));
		hill-=.19*exp(-pow(abs(p.x-.52)*4.5,2.));
		float height=y-hill;
		vec3 ridge=mix(dusk*1.6,vec3(.032,.038,.029),t*.27)+(.34-.085*t)*mist;
		ridge+=.095*(1.-smoothstep(.02,.13,abs(height)));
		dye=mix(dye,ridge,1.-smoothstep(-.002,.002,height));
		dye+=bronze*(1.-smoothstep(.001,.002+fwidth(height),abs(height)))*.59;
	}
	float waves=field(p*vec2(47.,155.));
	float water=1.-smoothstep(.236,.239,y);
	float streak=exp(-abs(p.x-.724)*11.)*smoothstep(.49,.89,waves);
	dye=mix(dye,dusk*(.84+.54*waves)+bronze*streak*1.47,water);
	dye*=.9+.23*fibre+.1*field(p*vec2(33.,83.));
	ALBEDO=dye*.46;
	EMISSION=dye*(.41+.21*smoothstep(.69,.99,y));
	ROUGHNESS=.73;
	SPECULAR=.12;
}