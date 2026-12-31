shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
varying float slope;
#include "littoral.gdshaderinc"
void vertex(){p=VERTEX;slope=1.-abs(NORMAL.y);}
void fragment(){
	vec2 q=p.xz;
	float closeup=1.-smoothstep(.021,.14,length(fwidth(q)));
	float sand=smoothstep(42.,52.,-p.y)*smoothstep(129.,142.,p.z);
	float patch=field(q*.4)+.5*field(q*1.3);
	vec2 grain_uv=mat2(vec2(.86,.51),vec2(-.51,.86))*(q-vec2(-59.,155.));
	float grain=field(grain_uv*164.);
	float grit=.61*(field(grain_uv*34.)-.5)+.43*(field(q*71.)-.5);
	float macro=1.-smoothstep(.004,.026,length(fwidth(q)));
	float shell=smoothstep(.74,.95,field(grain_uv*56.+3.*grain));
	float wet=sand*(1.-smoothstep(-53.8,-52.83,p.y-.27*patch));
	float comb=sin(q.y*9.+q.x*3.+patch*7.+field(q*2.)*.61);
	float speck=field(q*11.);
	float ridges=comb*.041*sand;
	float heath=field(q*2.3)+.65*field(q*5.7);
	float variation=mix(.47,.137,sand)*(patch-.72)+ridges;
	variation+=(1.-sand)*(.28*(heath-.82)-.27);
	variation+=closeup*(.32*grit-.29*smoothstep(.8,.98,speck));
	variation+=macro*(.52*(grain-.5)-.46*shell);
	float h;
	vec3 stone=weather(p,1.-slope,.56,h);
	float exposed=smoothstep(.14,.46,slope+.43*(patch-.79)+.094*(heath-.71));
	vec3 scrub=mix(vec3(.019,.039,.021),vec3(.139,.174,.049),smoothstep(.28,1.37,patch));
	scrub=mix(scrub,COLOR.rgb*.67,.25);
	scrub*=.68+.51*heath+.27*grit*closeup;
	float bank=smoothstep(.13,.57,slope);
	float base_light=.8+.17*smoothstep(.11,.76,patch);
	vec3 ground=mix(scrub,stone*(.72+.28*bank),exposed)*base_light;
	ALBEDO=mix(ground,COLOR.rgb*vec3(.93,.95,.99)*(1.+variation)*(1.-.41*wet),sand);
	ROUGHNESS=.88-.49*wet;
	vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
	NORMAL=crag_normal(n,VERTEX,mix(mix(.028*heath+.009*grit,h*1.49,exposed),.063*ridges+.004*grit+.0015*macro*grain,sand));
}
