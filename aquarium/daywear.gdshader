shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
uniform int cut = 0;
instance uniform bool studio = false;

instance uniform vec4 drape=vec4(0.);
instance uniform vec4 stride=vec4(0.);
void vertex() {
	if (cut==1 && COLOR.a>.5 && UV.y<1.079) {
		float lower=1.-smoothstep(.68,1.041,UV.y);
		float wave=sin(UV.x*33.+UV2.x*13.);
		float flex=lower*lower*(.86+.14*wave);
		VERTEX.xz+=flex*(drape.xy+drape.z*vec2(UV2.x,-UV.x));
		VERTEX.y+=flex*(.63*drape.w+.31*wave*length(drape.xy));
		// Keep the upper pleats attached and give only the leading knee room.
		float side=smoothstep(-.18,.18,UV.x);
		float reach=mix(stride.x,stride.y,side);
		float direction=sign(UV2.x);
		float sweep=max(0.,-direction*reach);
		float weight=smoothstep(.0,.13,abs(UV2.x))*lower;
		float span=smoothstep(.12,.84,sweep);
		VERTEX.z+=direction*weight*(span*.098+.025*stride.w);
		VERTEX.y+=weight*span*.023;
		VERTEX.z-=lower*.193*stride.z;
		VERTEX.y+=lower*stride.z*(.109-.36*UV2.x);
	}
	if (cut==0 && COLOR.a>.5 && abs(UV.x)<.046 && UV2.x<-.132) {
		float end=1.-smoothstep(1.15,1.335,UV.y);
		VERTEX.x+=end*drape.x*.66;
		VERTEX.z-=end*abs(drape.y)*.36;
	}
}
float hem(float d, float w) {
	float aa = max(.0004, .64*fwidth(d));
	return 1.0-smoothstep(w-aa,w+aa,abs(d));
}
void fragment() {
	float x = abs(UV.x);
	float y = UV.y;
	float z = UV2.x;
	float a = UV2.y;
	float sleeve = smoothstep(.21,.25,x);
	vec3 cream = vec3(.97,.858,.696);
	vec3 navy = vec3(.039,.056,.111);
	vec3 gilt = vec3(.88,.48,.134);
	vec3 mint = vec3(.188,.536,.502);
	vec3 shade;
	if (cut==0){
		float line = y-.938-.007*sin(36.*x+z*8.);
		shade = mix(navy,mint,smoothstep(-.002,.002,line));
		shade = mix(shade,vec3(.09,.298,.32),hem(line-.017,.017));
		shade = mix(shade,cream,hem(line-.031,.002));
		vec3 arm = mix(mint,cream,smoothstep(.241,.244,a));
		arm = mix(arm,vec3(.102,.337,.342),hem(a-.235,.013));
		arm = mix(arm,cream,hem(a-.231,.0024));
		arm = mix(arm,mint,hem(a-.537,.029));
		shade = mix(shade,arm,sleeve);
	} else if (cut==1){
		shade = mix(navy*.53,cream,smoothstep(.983,.987,y));
		shade = mix(shade,navy,hem(y-1.054,.026));
		shade = mix(shade,gilt,hem(y-1.058,.0024));
		vec3 arm = mix(cream,navy,smoothstep(.477,.481,a));
		arm = mix(arm,cream,hem(a-.507,.003)+hem(a-.52,.0024));
		shade = mix(shade,arm,sleeve);
	} else {
		float belt = y-1.019-.005*cos(x*26.);
		vec3 denim = vec3(.069,.123,.207);
		shade = mix(denim,vec3(.892,.409,.29),smoothstep(.00,.004,belt));
		shade = mix(shade,navy,hem(belt+.017,.017));
		shade = mix(shade,gilt,hem(belt+.008,.0016));
		shade = mix(shade,vec3(.91,.417,.309),sleeve);
		shade = mix(shade,cream,sleeve * max(hem(a-.516,.029),hem(a-.467,.006)));
	}
	float pattern=field(vec2(UV.x+z*.41,y*.93)*335.);
	shade = mix(shade,COLOR.rgb,COLOR.a)*(.95+.091*pattern);
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL*(FRONT_FACING ? 1. : -1.);
	float key = dot(n,normalize(vec3(-.37,.77,-.51)));
	float lighting = .71 + .305*smoothstep(-.116,.047,key) + .124*smoothstep(.5,.79,key);
	float contour=1.-smoothstep(.025,.18,abs(dot(NORMAL,VIEW)));
	vec3 dye=shade*lighting*mix(1.,.61,contour);
	ALBEDO=studio ? vec3(0.) : dye;
	EMISSION=dye*(studio ? 1. : .028);
	ROUGHNESS=.83;
	SPECULAR=.19;
}
