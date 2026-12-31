shader_type spatial;
#include "shore_noise.gdshaderinc"

void fragment(){
	// UV follows the cross section, UV2.x measures length along the curved stem.
	vec2 p=UV*6.4+UV2.y;
	float h=UV2.x;
	float knot=field(p*.61+vec2(.47,-.34)*h);
	vec2 winding=p+vec2(.68,-.39)*knot+vec2(.46*sin(.89*h),.35*cos(.76*h));
	float ridges=field(winding*1.78+vec2(.41,.68)*h);
	float splits=field(winding*4.7+vec2(-1.54,1.86)*h);
	float fine=1.-smoothstep(.034,.21,length(fwidth(UV)));
	float grit=field(p*16.+vec2(11.37,-9.12)*h);
	float fissure=1.-smoothstep(.012,.129,abs(ridges+.16*splits-.58));
	vec3 wood=mix(vec3(.061,.033,.019),vec3(.212,.131,.081),knot*.61+splits*.39);
	wood*=.94+.29*ridges+fine*(.42*(grit-.5)-.39*fissure);
	ALBEDO=wood;
	SPECULAR=.105;
	ROUGHNESS=.89+.08*fissure;
}
