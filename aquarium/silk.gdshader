shader_type spatial;
render_mode cull_disabled;
#define FIN
#include "swim.gdshaderinc"

#include "pearl.gdshaderinc"
// Variable cells follow the sail and break up regular printed dots.
float rosette(vec2 q){
	vec2 cell=floor(q);
	float a=grain_id(cell),b=grain_id(cell+15.);
	vec2 d=fract(q)-.5+.28*(vec2(a,b)-.5);
	d.x+=.26*d.y*sin(23.*a);
	float w=clamp(length(fwidth(q))*.23,.032,.26);
	return 1.-smoothstep(.13+.16*b-w,.13+.16*b+w,length(d));
}
void fragment(){
	vec3 folds=cross(dFdx(VERTEX),dFdy(VERTEX));
	folds*=inversesqrt(max(1.e-28,dot(folds,folds)));
	NORMAL=normalize(mix(faceforward(NORMAL,-VIEW,NORMAL),faceforward(folds,-VIEW,folds),.82));
	float u=UV.x;
	bool sail=flex>0.;
	vec2 p=fan+vec2(individual,individual*.57);
	float cloud=stipple(p*16.);
	float speck=stipple(p*73.);
	float rib=UV.y*(sail?12.:18.)+.113*sin(22.*UV.y+2.*u)+.058*cloud;
	float ridge=abs(fract(rib+.5)-.5);
	float aa=fwidth(rib);
	float fork=.236*smoothstep(.09+.18*cloud,.67+.18*speck,u);
	float split=abs(ridge-fork);
	float web=1.-smoothstep(.014,.062+aa*.25,split);
	float fine=1.-smoothstep(.12,.48,aa);
	float lines=mix(.16,web,fine);
	float pin=cos(rib*31.416+sin(24.*u+29.*UV.y))*(1.-smoothstep(.05,.21,aa));
	float fold=.5+.5*cos(53.*UV.y+u*3.+cloud*1.9);
	float fringe=smoothstep(.65,.986,u+.09*(cloud-.5));
	vec3 base=accent;
	float k=0.;
	float opacity=.87-.23*u-.22*fringe;
	vec3 black=vec3(.004,.006,.011);
	if(pattern==0){
		k=smoothstep(.637,.771,stipple(p*14.+.26*cloud));
	}else if(pattern==1){
		base=mix(vec3(.46,.036,.012),vec3(.974,.093,.021),cloud);
	}else if(pattern==2||pattern==11){
		vec2 grass=p*vec2(29.,31.)+.36*sin(p.yx*31.)+.51*vec2(cloud,stipple(p*22.));
		k=rosette(grass);
		base=pattern==2?mix(vec3(.37,.49,.088),vec3(.824,.734,.243),cloud):mix(vec3(.023,.106,.375),vec3(.13,.61,.94),cloud);
	}else if(pattern==3){
		float pool=smoothstep(.08,.83,u+.17*cloud);
		base=mix(vec3(.022,.223,.569),vec3(.116,.078,.211),pool);
		base=mix(base,vec3(.024,.034,.093),smoothstep(.41,.93,fold*.68+.54*cloud)*pool);
		float smoke=smoothstep(.44,.94,u)*smoothstep(.47,.79,.53*cloud+.47*stipple(vec2(u*5.,UV.y*31.)));
		base=mix(base,vec3(.006,.011,.023),.86*smoke);
		base+=vec3(.109,.058,.081)*fringe*cloud;
		opacity=.85-.22*u+.11*fold-.13*fringe;
	}else if(pattern==4){
		base=mix(vec3(.824,.076,.122),vec3(.848,.284,.287),cloud*u);
	}else if(pattern==5){
		base=mix(vec3(.009,.042,.196),vec3(.018,.217,.579),.36*fold+.41*cloud);
	}else if(pattern==6){
		base=mix(vec3(.63,.553,.37),vec3(.83,.87,.845),cloud);
	}else if(pattern==7||pattern==15){
		vec2 q=p*(pattern==7?vec2(24.,22.):vec2(14.,19.));
		k=pattern==7?1.-filigree(q):smoothstep(.44,.72,stipple(q+.47*sin(q.yx*2.6)));
		base=pattern==7?vec3(.868,.472,.072):mix(vec3(.71,.284,.026),vec3(.443,.62,.21),1.-smoothstep(.16,.51,u));
	}else if(pattern==8){
		vec2 q=p*vec2(11.,13.)+.37*sin(p.yx*27.)+.51*cloud;
		k=smoothstep(.413,.589,stipple(q)+.24*(speck-.5));
		base=mix(vec3(.035,.219,.474),vec3(.932,.109,.023),smoothstep(.15,.46,u+.28*cloud));
	}else if(pattern==9){
		opacity=.23-.16*fringe;
		base=vec3(.473,.62,.692);
	}else if(pattern==10){
		base=mix(vec3(.748,.019,.006),vec3(.962,.068,.012),.47*cloud+.4*fold);
		opacity+=.073;
	}else if(pattern==12){
		k=smoothstep(.3,.628,cos(37.*UV.y+4.*u+3.7*cloud))*(.38+.61*cloud);
	}else if(pattern==13){
		base=mix(vec3(.987,.308,.356),vec3(.97,.661,.643),.52*cloud+.42*u);
		opacity*=.76;
	}else if(pattern==14){
		base=vec3(.006,.008,.016)+.014*cloud;
		opacity+=.115;
	}
	float dye=pattern>=0?intensity:0.;
	base=mix(base,accent,inherited.y*.89);
	base=mix(base,mix(black,ink,inherited.z),k);
	ALBEDO=mix(mix(vec3(.35,.301,.21),COLOR.rgb,.36),base,dye);
	if(pattern<0) ALBEDO=COLOR.rgb;
	float bridge=1.-smoothstep(.045,.34,u+.042*speck);
	if(!sail&&pattern>=0){
		vec3 anchor=root_color;
		if(pattern==3||pattern==5)anchor=vec3(.012,.026,.084);
		if(pattern==1||pattern==14)anchor=black;
		ALBEDO=mix(ALBEDO,anchor,bridge*dye);
	}
	ALBEDO*=.672+.39*fold+.173*cloud+.177*pin+.357*(speck-.5);
	ALBEDO+=lines*mix(vec3(.039),base*.5,.75);
	ALPHA=clamp((sail?COLOR.a:1.)*(opacity+.112*lines+.054*pin+.109*(speck-.5))*(.59+.48*intensity),.046,.99);
	if(sail && fan.y<0.){
		ALBEDO=mix(ALBEDO,vec3(.46,.51,.48),.35);
		ALPHA*=.54+.39*lines;
	}
	if(!sail){
		ALPHA=mix(ALPHA,.99,bridge);
		ALPHA*=1.-.78*smoothstep(.851,1.04,u+.061*speck);
	}
	float scatter=stipple(vec2(u*53.,UV.y*341.));
	float silk=cos(6.283*(ridge+fork)*2.45+scatter*1.1);
	ALBEDO*=.8+.34*scatter+.17*silk*fine+.17*speck;
	ALBEDO+=vec3(.114,.131,.168)*lines*(.36+.49*scatter)*(1.-bridge);
	if(pattern==3) ALBEDO*=.59+.57*cloud+.22*fold;
	float pearl=(pattern==3||pattern==5||pattern==11)?.59:(pattern==6?.27:.061);
	vec3 hue=pattern==6?vec3(.997,.892,.736):vec3(.049,.617,.954);
	vec3 edge=pattern==6?vec3(.54,.821,.912):vec3(.274,.143,.804);
	float gleam=pearl*(.12+.41*lines+.54*fold)*dye*(1.-k)*(.41+.59*(1.-u));
	EMISSION=pearl_flash(fan,NORMAL,VIEW,VERTEX,VIEW_MATRIX,hue,edge,gleam,.096*lines);
	ROUGHNESS=.49;
	SPECULAR=.19;
	vec3 src=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(src+vec3(.00001)),key_rgb*key_light.w*radiance,false,UV,vec2(25.,32.),sail?12.:18.);
}
