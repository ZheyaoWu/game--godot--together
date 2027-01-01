shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform bool coast=false;
instance uniform bool studio = false;
instance uniform bool still = false;
instance uniform bool throat = false;
// xy = focus offset in the iris, z = blink, w = expression
instance uniform vec4 expression = vec4(0.0);
// Lateral follow-through, longitudinal swing, twist and lift in model space.
instance uniform vec4 locks = vec4(0.0);
varying vec3 local_pos;

void vertex(){
	vec4 mood=still ? vec4(0.) : expression;
	if (!throat) {
		if (UV.y>.9) {
			// Each lid and the covered cornea share a baked closure curve.
			VERTEX.yz+=UV2*mood.z;
		} else if (UV.y>0.) {
			VERTEX.y+=.0017*mood.w-.0026*mood.z;
		}
		if (UV.x>.5 && UV.x<1.5 && !still) {
			float long_lock=UV2.y;
			float tip=1.-smoothstep(coast ? 1.46 : 1.405,1.568,VERTEX.y);
			float fringe=(1.-smoothstep(1.548,1.647,VERTEX.y))*(1.-tip);
			float w=(.55+.45*long_lock)*(.74+.42*UV2.x)*(tip+.18*fringe);
			if(coast) w*=.45;
			VERTEX.xz+=w*(locks.xy+locks.z*vec2(VERTEX.z,-VERTEX.x));
			VERTEX.y+=w*(locks.w+.12*abs(locks.x));
		}
		float lip=1.-smoothstep(.001,.012,abs(VERTEX.y-1.479));
		lip*=1.-smoothstep(.015,.024,abs(VERTEX.x));
		lip*=1.-smoothstep(-.081,-.065,VERTEX.z);
		VERTEX.y+=(coast ? .001 : .0023)*lip*mood.w*smoothstep(.002,.015,abs(VERTEX.x));
	}
	local_pos=VERTEX;
}

float disc(vec2 p,float r,float blur){
	return 1.-smoothstep(r-blur,r+blur,length(p));
}
// Surface stays fixed. The irises move independently of the reflected sky.
vec3 iris(vec3 p, vec4 mood){
	vec2 q=vec2((p.x-sign(p.x)*.0409)/.01695,(p.y-1.543)/.01665);
	if(coast) q=vec2((p.x-sign(p.x)*.03646)/.01007,(p.y-1.54363)/.01051);
	vec2 v=q-mood.xy;
	float aa=clamp(fwidth(v.x)*.6,.012,.12);
	float r=length(v);
	float theta=atan(v.y,v.x+.00001);
	float fibers=.5+.25*sin(26.*theta)+.25*sin(39.*theta+.7);
	float shade=1.-smoothstep(-.18,.54,v.y);
	vec3 purple=mix(vec3(.036,.017,.062),vec3(.466,.175,.484),shade);
	float arc=1.-smoothstep(.04,.23,abs(r-.692));
	purple+=arc*(.32+fibers*.45)*vec3(.32,.122,.23);
	purple=mix(purple,vec3(.925,.545,.766),smoothstep(.28,.89,-v.y)*.85);
	purple=mix(purple,vec3(.058,.02,.058),smoothstep(.79,.96,r));
	purple=mix(purple,vec3(.029,.012,.044),disc((v-vec2(0.,.03))*vec2(1.27,1.),.407,aa));
	purple+=vec3(.33,.16,.12)*disc((v+vec2(.02,.559))*vec2(.81,2.95),.33,.09);
	if(coast){
		purple=mix(vec3(.012,.046,.043),vec3(.124,.343,.199),shade);
		purple+=arc*vec3(.177,.219,.052)*(.48+.62*fibers);
		purple+=smoothstep(.32,.95,-v.y)*vec3(.32,.26,.073);
		purple=mix(purple,vec3(.014,.027,.023),max(disc(v*vec2(1.14,1.),.431,aa),smoothstep(.812,.98,r)));
	}
	vec3 white=mix(vec3(1.,.958,.929),vec3(.586,.443,.545),smoothstep(.12,.56,q.y));
	vec3 tint=mix(white,purple,1.-smoothstep(1.-aa,1.+aa,r));
	vec2 h=q-mood.xy*.53;
	float glint=disc((h-vec2(.424,.292))*vec2(1.,.94),.185,aa);
	glint+=disc(h-vec2(.658,.094),.065,aa);
	glint+=disc(h+vec2(.43,.446),.095,aa);
	glint+=disc(h+vec2(-.526,.397),.048,aa);
	if(coast) glint*=.76;
	return mix(tint,vec3(1.,.988,.936),clamp(glint,0.,1.)*(1.-mood.z));
}
void fragment(){
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL*(FRONT_FACING ? 1. : -1.);
	float lit=dot(n,normalize(vec3(-.46,.76,-.59)));
	float light=smoothstep(-.15,.18,lit);
	float facing=abs(dot(NORMAL,VIEW));
	vec3 tint=COLOR.rgb;
	if (throat) {
		float jaw=smoothstep(-.04,.025,local_pos.y-.32*local_pos.z);
		tint=mix(vec3(.995,.752,.653),vec3(.702,.352,.318),jaw);
		tint*=.935+.065*light;
	} else if (UV.y>1.5) {
		tint=iris(local_pos,still ? vec4(0.) : expression);
	} else if (UV.x<.5) {
		float shadow=smoothstep(.078,.124,abs(local_pos.x));
		tint*=mix(vec3(.916,.782,.771),vec3(1.),light*.41+.59*(1.-shadow));
		tint=mix(vec3(.192,.082,.093),tint,smoothstep(.006,.133,facing));
	} else if (UV.x<1.5) {
		float key=smoothstep(-.145,.018,lit);
		tint*=.8+.265*key;
		tint+=vec3(.035,.022,.023)*smoothstep(.46,.76,lit)*smoothstep(1.55,1.66,local_pos.y);
		tint*=.53+.47*smoothstep(.013,.176,facing);
	}
	ALBEDO=studio ? vec3(0.) : tint;
	ROUGHNESS=.94;
	EMISSION=tint*(studio ? 1. : .027);
}
