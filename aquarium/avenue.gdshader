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
	if(mode==3) world.xz=VERTEX.xz+vec2(0.,-70.);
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
		c+=vec3(.038,.082,.091)*glitter+vec3(.57,.76,.84)*day*smoothstep(1.55,2.,chop)*.17;
		c+=mix(vec3(.08,.42,.93),vec3(.88,.23,.074),block)*night*silhouette*.35*glitter*block;
		float lit=night*(1.-.61*quiet);
		float shimmer=smoothstep(.22,.91,glitter+.2*chop);
		vec3 led=mix(vec3(.012,.54,.98),vec3(.87,.04,.62),smoothstep(-.47,.7,sin(wave*.068)));
		float stripe=pow(.5+.5*cos(wave*.72+1.1*chop),4.);
		c+=led*lit*(.059+stripe*shimmer*.52)*smoothstep(79.,125.,-world.z);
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
	}else if(mode==3){
		vec2 road=abs(mod(world.xz-vec2(0.,29.),18.)-9.);
		float curb=min(road.x,road.y);
		float paving=smoothstep(1.26,1.58,curb);
		c=mix(vec3(.012,.024,.049),vec3(.109,.156,.20),day)*(.63+.62*paving);
		c+=vec3(.88,.47,.13)*night*exp(-abs(curb-1.52)*4.)*(.21+.19*cos(world.x+world.z));
	}else{
		float along=mode==0?world.x:world.z;
		float lateral=abs((mode==0?UV.y:UV.x)-.5)*6.;
		float aa=clamp(fwidth(lateral)*.53,.014,.24);
		float edge=1.-smoothstep(.026,.057+aa,abs(lateral-2.63));
		float center=1.-smoothstep(.037,.089+aa,lateral);
		float dashed=(1.-smoothstep(.016,.036+aa,abs(lateral-1.34)))*step(.65,fract(along*.21));
		c=mix(c,vec3(.61,.59,.51)*(.21+.47*day),max(edge,dashed));
		c=mix(c,vec3(.95,.58,.15)*(.32+.57*day),center);
		c+=vec3(.045,.065,.105)*rain*night;
	}
	float mist=smoothstep(178.,478.,length(VERTEX)*.2);
	vec3 horizon=mix(vec3(.074,.067,.149),vec3(.72,.865,.89),day);
	ALBEDO=mix(c,mix(horizon,vec3(1.,.51,.24),gold),mist);
}
