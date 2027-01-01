shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
void fragment(){
	float flank=abs(UV.x);
	float phase=(UV.y-.19*flank+.055*flank*flank)*8.;
	float aa=fwidth(phase);
	float veins=(1.-smoothstep(.018,.073+aa,abs(fract(phase)-.5)))*(1.-smoothstep(.12,.52,aa));
	float rib=(1.-smoothstep(.014,.046+fwidth(UV.x),flank))*(1.-UV.y);
	float mottling=field(UV*vec2(7.,19.))-.5;
	float edge=smoothstep(.78,.99,flank);
	vec3 pigment=COLOR.rgb*(.79+.14*UV.y+.13*edge+.18*mottling);
	ALBEDO=pigment+vec3(.25,.32,.06)*(.12*veins+.52*rib);
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	BACKLIGHT=pigment*.28;
	SPECULAR=.19;
	ROUGHNESS=.54+.17*flank;
}
