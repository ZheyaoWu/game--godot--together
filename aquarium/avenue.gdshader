shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
uniform int mode;
uniform float lift;
uniform vec3 cruise;
varying vec3 world;
float hash(float i){return fract(sin(i*91.13)*539.45);}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*.2;
	if(mode==1) VERTEX.y+=lift*(1.-smoothstep(23.,51.,abs(VERTEX.z-52.)));
	if(mode==2) world.xz=VERTEX.xz+vec2(0.,-106.);
}
void fragment(){
	float night=1.-smoothstep(.12,.95,day-.65*gold);
	vec3 c=vec3(.012,.02,.04)+day*vec3(.095,.127,.15);
	if(mode==2){
		float wave=world.x+.38*sin(5.*world.z+TIME*1.6)+.13*sin(world.x*3.+world.z*11.-TIME);
		float glitter=.63+.21*sin(world.x*2.3+world.z*5.+TIME)+.15*sin(world.z*7.-TIME*1.3+wave*3.1);
		float streak=pow(.5+.5*sin(wave*1.22+2.6*sin(wave*.54)),5.)*hash(floor(wave*.46));
		streak*=smoothstep(100.,132.,-world.z)*.72+.13;
		c=mix(vec3(.012,.03,.068),vec3(.036,.151,.235),day);
		c+=vec3(.98,.68,.25)*glitter*(streak*.63*night+gold*.5);
		float chop=sin(world.z*9.3+TIME+sin(world.x*1.46))+sin(world.z*4.+world.x*.75-TIME);
		float block=hash(floor((wave+.74*chop)*.087));
		float silhouette=smoothstep(92.,137.,-world.z+block*20.+chop*2.);
		vec3 surface=mix(vec3(.14,.45,.56),vec3(.035,.14,.24),silhouette);
		c=mix(c,surface,day*.71*(1.-.7*gold));
		c+=vec3(.038,.082,.091)*glitter+vec3(.57,.76,.84)*day*smoothstep(1.7,2.,chop)*.53;
		c+=mix(vec3(.08,.42,.93),vec3(.88,.23,.074),block)*night*silhouette*.35*glitter*block;
		float lit=night*(1.-.61*quiet);
		float shimmer=smoothstep(.22,.91,glitter+.2*chop);
		vec3 led=mix(vec3(.012,.54,.98),vec3(.87,.04,.62),smoothstep(-.47,.7,sin(wave*.068)));
		float stripe=pow(.5+.5*cos(wave*.72+1.1*chop),4.);
		c+=led*lit*(.059+stripe*shimmer*.82)*smoothstep(79.,125.,-world.z);
		if(abs(cruise.z)>.5){
			vec2 delta=world.xz-cruise.xy;
			float x=delta.x*cruise.z;
			float z=abs(delta.y);
			float wake=abs(z-3.38+min(0.,x-9.)*.17+.27*chop);
			float foam=(1.-smoothstep(.09,1.32,wake))*smoothstep(-57.,6.,x)*(1.-smoothstep(10.,18.,x));
			foam+=smoothstep(0.,.29,glitter)*smoothstep(-58.,-19.,x)*(1.-smoothstep(-19.,-15.,x))*(1.-smoothstep(1.,4.,z))*.46;
			float mirror=(1.-smoothstep(11.,21.,abs(x+chop)))*(1.-smoothstep(3.,16.,z));
			c+=mix(vec3(.02,.66,1.),vec3(1.,.38,.16),shimmer)*mirror*(.26+shimmer*.58)+vec3(.35,.76,.94)*foam*(.28+.7*shimmer);
		}
	}else{
		vec2 road=mode==0?world.xz:world.zx;
		float lane=(mode==0?UV.y:UV.x)*6.;
		float sign_dir=UV.y<.5?-1.:1.;
		if(mode==1) sign_dir=UV.x<.5?-1.:1.;
		float speed=4.+hash(floor(lane))*3.;
		float along=road.x+sign_dir*TIME*speed;
		float car=mod(along,7.)-3.5;
		float offset=abs(fract(lane)-.5);
		float beam=exp(-offset*offset*17.-car*car*1.64);
		vec3 tint=sign_dir>0.?vec3(1.,.054,.014):vec3(1.,.9,.63);
		float traffic=step(.22,hash(floor(along/7.)+floor(lane)*29.));
		float vehicle=(1.-smoothstep(.54,.83,abs(car)))*(1.-smoothstep(.21,.34,offset));
		vec3 body=mix(vec3(.068,.13,.19),vec3(.93,.85,.69),step(.58,traffic*hash(floor(along/7.))));
		c=mix(c,body,vehicle*traffic*day);
		c+=traffic*tint*(beam*3.4+.27*exp(-abs(car)*.96))*(.02+night)*(1.-quiet*.72);
		float rail=mode==0?UV.y:UV.x;
		if(mode==0){
			float band=smoothstep(.40,.464,abs(rail-.5));
			c=mix(c,vec3(1.,.74,.105)*(.27+night*1.06),band);
			c+=vec3(.53,.32,.04)*night*pow(abs(rail-.5)*2.,6.);
		}else if(abs(rail-.5)>.467) c=vec3(1.,.61,.23)*(.24+night*.93);
	}
	float mist=smoothstep(178.,478.,length(VERTEX)*.2);
	vec3 horizon=mix(vec3(.074,.067,.149),vec3(.72,.865,.89),day);
	ALBEDO=mix(c,mix(horizon,vec3(1.,.51,.24),gold),mist);
}
