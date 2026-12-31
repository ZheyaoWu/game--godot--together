shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
uniform int cut = 0;
instance uniform bool studio = false;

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
	float lighting = .74 + .31*smoothstep(-.12,.18,key) + .14*max(0.,key);
	float contour=1.-smoothstep(.025,.18,abs(dot(NORMAL,VIEW)));
	vec3 dye=shade*lighting*mix(1.,.61,contour);
	ALBEDO=studio ? vec3(0.) : dye;
	EMISSION=dye*(studio ? 1. : .028);
	ROUGHNESS=.83;
	SPECULAR=.19;
}
