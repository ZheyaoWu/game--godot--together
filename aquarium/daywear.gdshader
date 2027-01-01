shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
uniform int cut = 0;
instance uniform bool studio = false;

instance uniform vec4 drape=vec4(0.);
instance uniform vec4 stride=vec4(0.);
void vertex() {
	if(cut==3 && UV2.y>2.5){
		bool long_coat=UV2.y<3.5;
		float fall=long_coat ? 1.-smoothstep(.16,.982,UV.y) : .3*(1.-smoothstep(1.07,1.326,UV.y));
		VERTEX.xz+=fall*(drape.xy+drape.z*vec2(UV2.x,-UV.x));
		VERTEX.y+=fall*drape.w;
		if(long_coat){
			float dir=sign(UV2.x);
			float reach=mix(stride.x,stride.y,smoothstep(-.21,.21,UV.x));
			float open=smoothstep(.005,.126,abs(UV2.x));
			// Wrap each front panel around the leading thigh and knee.
			float knee=1.-smoothstep(.423,.966,UV.y);
			float lead=max(0.,max(stride.x,stride.y));
			float sweep=max(0.,-reach*dir);
			if(dir<0.) sweep=mix(sweep,lead,.47);
			VERTEX.z+=dir*open*knee*(.294*sweep+.054*stride.w)-fall*.135*stride.z;
			VERTEX.y+=fall*(.144-.45*UV2.x)*stride.z;
			VERTEX.x+=sign(UV.x)*fall*(.028*stride.w+.052*stride.z);
		}
	}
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
	if(cut>=4){
		float leg=1.-smoothstep(.901,.912,y+.006*sin(33.*x+8.*z));
		float arm=smoothstep(.212,.249,x);
		vec3 cloth;
		vec3 trouser;
		if(cut==4){
			// Breton jersey, with the sleeve repeat following its own grain.
			float t=mix(1.318-y,a,arm);
			float stripe=hem(mod(t+.01,.051)-.0255,.0085)*smoothstep(.058,.062,t);
			cloth=mix(cream,navy,stripe);
			cloth=mix(cloth,navy,arm*smoothstep(.497,.499,a));
			cloth=mix(cloth,vec3(.14,.52,.5),arm*hem(a-.519,.002));
			trouser=vec3(.034,.071,.114);
		} else if(cut==5){
			float placket=.047+.031*(y-.93)/.432+.012*cos(7.272*(y-.93));
			cloth=mix(cream,vec3(.135,.193,.122),smoothstep(placket-.002,placket,x));
			cloth*=1.-.34*arm*smoothstep(.45,.455,a);
			cloth=mix(cloth,vec3(.34,.327,.19),arm*hem(a-.507,.003));
			trouser=vec3(.072,.128,.183);
		} else {
			float edge=(y-1.238)*.91;
			float shirt=(1.-smoothstep(edge-.002,edge+.002,x))*smoothstep(.03,.068,-z);
			vec3 knit=vec3(.443,.128,.062);
			float cuff=max(arm*smoothstep(.483,.49,a),hem(y-.943,.032)*(1.-arm));
			float knit_x=mix(UV.x,z,arm);
			float rib=sin(1280.*knit_x)*.055*(1.-smoothstep(.001,.004,fwidth(knit_x)));
			knit*=1.+rib-cuff*.285;
			cloth=mix(knit,cream,shirt);
			trouser=vec3(.059,.055,.066);
		}
		shade=mix(cloth,trouser,leg*(1.-arm));
	} else if (cut==3){
		shade=COLOR.rgb;
	} else if (cut==0){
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
	if(cut==3 && UV2.y>2.5){
		float seam=sin(atan(UV.x,-z+.0001)*11.+UV.y*1.8);
		float occlusion=UV2.y>3.5 ? smoothstep(1.27,1.386,UV.y) : smoothstep(.77,1.01,UV.y);
		shade*=1.04+.049*seam-.18*occlusion;
	}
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
