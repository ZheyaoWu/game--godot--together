shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying float slope;
#include "shore_noise.gdshaderinc"
void vertex(){p=VERTEX;slope=1.-abs(NORMAL.y);}
void fragment(){
	vec2 q=p.xz;
	float closeup=1.-smoothstep(.021,.14,length(fwidth(q)));
	float sand=smoothstep(42.,52.,-p.y);
	float patch=field(q*.4)+.5*field(q*1.3);
	float grit=field(q*23.)-.5;
	float wet=sand*(1.-smoothstep(-53.8,-52.83,p.y-.27*patch));
	float comb=sin(q.y*9.+q.x*3.+patch*7.+field(q*2.)*.61);
	float speck=field(q*11.);
	float ridges=comb*.041*sand;
	float heath=field(q*2.3)+.65*field(q*5.7);
	float variation=mix(.47,.137,sand)*(patch-.72)+ridges;
	variation+=(1.-sand)*(.28*(heath-.82)-.27);
	variation+=closeup*(.32*grit-.29*smoothstep(.8,.98,speck));
	vec3 base=mix(COLOR.rgb,vec3(.099,.077,.06),.79*(1.-sand)*smoothstep(.24,.78,slope)*(1.-smoothstep(.44,1.24,patch)));
	ALBEDO=base*vec3(.93,.95,.99)*(1.+variation)*(1.-.41*wet);
	ROUGHNESS=.88-.49*wet;
	NORMAL=normalize(NORMAL+.077*vec3(1.,.35,0.)*ridges*20.+vec3(.19*grit,.17*(speck-.5),0.)*closeup);
}
