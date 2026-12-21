shader_type spatial;
render_mode unshaded;
#include "vista.gdshaderinc"
varying vec2 coord;
void vertex(){coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;}
uniform float rainfall=0.;
void fragment(){
	ALBEDO=landscape(coord);
	if(rainfall>0.){
		vec2 p=coord*vec2(6.,.76);
		p.x-=p.y*.9;
		p.y+=TIME*5.+rnd(vec2(floor(p.x),2.))*8.;
		float rain=(1.-smoothstep(.01,.09,abs(fract(p.x)-.5)))*smoothstep(.77,1.,fract(p.y));
		ALBEDO=mix(ALBEDO,ALBEDO*vec3(.55,.69,.78)+vec3(.12,.17,.21)*rain*step(.5,rainfall),rainfall);
	}
}
