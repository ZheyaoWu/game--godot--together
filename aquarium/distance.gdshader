shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float day;
uniform float gold;
uniform float rain;
uniform float metre = 6.8;
varying vec3 normal_world;
float rand2(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1031,.11369,.13787));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float grain(vec2 u){
	vec2 id=floor(u), r=fract(u);
	r=r*r*(3.-2.*r);
	return mix(mix(rand2(id),rand2(id+vec2(1,0)),r.x),mix(rand2(id+vec2(0,1)),rand2(id+vec2(1)),r.x),r.y);
}

varying vec3 land;
varying flat float kind;
varying vec3 local;
uniform vec3 sun_dir=vec3(.55,.71,.4);
void vertex(){
	kind=INSTANCE_CUSTOM.x;
	local=VERTEX;
	if(kind==1.){
		// Vary each boulder in object space, preserving coincident seam vertices.
		vec3 seed=INSTANCE_CUSTOM.yzw;
		vec3 v=VERTEX;
		float cut=grain(v.xy*3.6+v.z*2.8+seed.xz);
		float chip=grain(v.zy*7.3+v.x*5.6+seed.zx);
		VERTEX*=.82+.27*cut+.13*chip;
		VERTEX.xz+=v.y*(fract(seed.xz*7.1)-.5)*.35;
	}
	land=(mat3(MODEL_MATRIX)*VERTEX)/metre+INSTANCE_CUSTOM.yzw;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
// Veins follow the bedding plane across the cliff and wrap over broken faces.
float stone_field(vec3 v,vec3 mix_axis){
	return dot(vec3(grain(v.zy),grain(v.xz),grain(v.xy)),mix_axis);
}
vec3 bedrock(vec3 p,vec3 n,vec3 tint,float sun,float range_m,float occlusion){
	vec3 weights=pow(abs(n),vec3(3.));
	weights/=max(.001,dot(weights,vec3(1.)));
	float warp=grain(p.xz*.104+p.y*.027);
	float fault=stone_field(p*.53,weights);
	float bedding=p.y+.21*p.x+.14*p.z+warp*1.72+fault*.29;
	vec3 q=vec3(p.x+.21*p.y,bedding,p.z-.19*p.y);
	float grain_a=stone_field(q*vec3(1.26,4.52,1.52),weights);
	float fine=stone_field(q*vec3(5.2,12.7,6.),weights);
	float dust=stone_field(p*29.,weights);
	float grit=(grain_a*.48+fine*.34+dust*.18);
	float ledge=bedding*.41+.83*grain(p.xy*.29+p.z*.078)+.081*grain_a+.066*fine+.31*grain(vec2(p.x*.63,p.z*.54)+fault*.37);
	float aa=clamp(fwidth(ledge),.004,.45);
	float edge=abs(fract(ledge)-.5);
	float split=(1.-smoothstep(.008,.046+aa,edge))*(1.-smoothstep(.07,.5,aa));
	float block=grain(vec2(p.x+p.z*.31-p.y*.19,p.y*.19)*.81);
	float joint=1.-smoothstep(.005,.036,abs(block+.06*grain_a-.44));
	float fissure=(.53*split+.44*joint)*smoothstep(.18,.67,.48*grain_a+.27*fault+.36*warp);
	float layer=grain(vec2(ledge+.17*grain_a,block*2.));
	// Perturb the lighting normal by the surface gradient of the bedding.
	vec3 a=dFdx(p),b=dFdy(p);
	vec3 tx=cross(b,n),ty=cross(n,a);
	float det=dot(a,tx);
	float detail=1.-smoothstep(.045,.32,max(length(a),length(b)));
	float height=.068*grain_a+.024*fine+.093*fault-.066*fissure+.009*dust;
	vec3 grad=(dFdx(height)*tx+dFdy(height)*ty)*sign(det)/max(.00000001,abs(det));
	vec3 micro=normalize(n-clamp(grad,vec3(-.59),vec3(.59))*(.26+.59*detail));
	float key=max(0.,dot(micro,sun_dir));
	float mineral=stone_field(p*vec3(2.6,2.4,3.1),weights);
	float rust=smoothstep(.47,.84,.42*mineral+.28*warp+.3*fault);
	float chalk=smoothstep(.57,.85,.31*layer+.44*fine+.25*mineral);
	vec3 stone=mix(vec3(.101,.098,.089),vec3(.47,.407,.305),clamp(layer*.51+fault*.48+.17*warp,0.,1.));
	if(kind==1.)stone=mix(stone,tint,.29);
	stone=mix(stone,vec3(.265,.16,.082),rust*.68);
	stone+=vec3(.184,.201,.188)*chalk;
	stone*=mix(vec3(.57,.71,.86),vec3(1.07,1.,.918),smoothstep(.06,.78,key));
	stone*=max(.092,.85+(grit-.46)*1.39-.12*(1.-fault)-fissure);
	float slope=clamp(n.y,0.,1.);
	float thicket=grain(p.xz*.22+fault*.26);
	float brush=stone_field(p*1.51,weights);
	float canopy=stone_field(p*3.37,weights);
	float forest=smoothstep(.18,.88,.43*warp+.42*thicket+.38*fault);
	vec3 moss=mix(vec3(.052,.069,.025),vec3(.186,.185,.071),brush);
	vec3 bush=mix(vec3(.012,.029,.017),vec3(.058,.092,.033),canopy);
	vec3 green=mix(moss,bush,forest);
	if(kind>=6.)green=mix(green,tint,.36);
	green*=clamp(.19+.66*brush+.59*canopy+.62*(fine-.5),.17,1.52);
	float cover=smoothstep(.42,.83,slope+.41*(thicket-.43)+.53*(brush-.47)+.22*(dust-.5));
	if(kind==1.)cover*=.71;
	cover=max(cover,.86*smoothstep(.49,.81,.49*thicket+.32*brush+.21*mineral+.26*slope));
	cover*=smoothstep(.41,3.6,p.y+fault-.56);
	float relief=clamp(.21+sun*.24+key*.69+.19*slope+.16*(grain_a-fine),.13,1.36);
	relief*=kind==1.?(.45+.55*smoothstep(-.45,.18,local.y)):occlusion;
	vec3 c=mix(stone,green,cover)*relief*(.8+.29*warp+.17*grit);
	c*=1.+.29*(dust-.5)*(1.-smoothstep(64.,145.,range_m));
	float wet=1.-smoothstep(.13,1.21,p.y+.32*grit-.19*warp);
	c*=1.-wet*.63-rain*.16;
	c+=vec3(.019,.044,.052)*wet*(.25+.75*max(0.,micro.z));
	c*=1.-.51*(1.-smoothstep(.04,.71,p.y));
	c+=wet*vec3(.042,.055,.061)*smoothstep(.52,.86,grit);
	float salt=1.-smoothstep(.015,.18,abs(p.y+.19*grit-.12));
	c+=vec3(.13,.16,.15)*salt*smoothstep(.22,.7,.32*dust+.68*fine);
	return c;
}
void fragment(){
	float range_m=length(VERTEX)/metre;
	vec3 n=normalize(normal_world);
	vec3 geometric=normalize(cross(dFdx(land),dFdy(land)));
	if(kind==1.) n=normalize(n*.53+geometric*sign(dot(n,geometric))*.47);
	float sun=max(0.,dot(n,sun_dir));
	vec3 rock=COLOR.rgb*(.32+sun*.95+.09*n.y);
	vec2 q=vec2(land.x*.82-land.z*.57,land.x*.57+land.z*.82)+land.y*vec2(.32,.47);
	float weather=grain(land.xy*vec2(.53,1.64)+land.z*.77);
	float brush=grain(q*1.38);
	float high=grain(q*3.41);
	if(kind==1.||kind>=6.){
		rock=bedrock(land,n,COLOR.rgb,sun,range_m,COLOR.a);
	}else if(kind==2.){
		float rim=smoothstep(.15,.65,length(local));
		rock=COLOR.rgb*(.36+.73*rim+.56*high+.5*weather);
	}else if(kind==3.){
		float floor_y=fract((local.y+.5)*round(length(MODEL_MATRIX[1].xyz)/metre/2.95));
		float occlusion=1.-smoothstep(.74,1.,floor_y)*.52;
		float trim=1.-smoothstep(.19,.49,abs(local.x));
		rock*=occlusion*(.68+.17*trim+.29*brush+.08*high);
		float shadow=grain(q*.37)*.69+high*.31;
		rock*=(.63+.37*smoothstep(-.48,-.14,local.y))*(.63+.37*smoothstep(.25,.57,shadow));
	}else if(kind==4.){
		vec2 tile=land.xz*vec2(4.3,3.1);
		float flute=sin(6.283*tile.x)*.12;
		rock*=.78+.26*rand2(floor(tile))+(flute-.27*step(.85,fract(tile.y)))*(1.-smoothstep(.23,.7,length(fwidth(tile))));
	}else if(kind==5.){
		rock=mix(rock*.32,vec3(.145,.213,.226),smoothstep(-.45,.5,local.y)*.61);
	}
	vec3 lit=rock*mix(vec3(.064,.104,.22),vec3(1.),day);
	if(kind==5.) lit+=vec3(.97,.52,.166)*(1.-day)*.73;
	lit*=mix(vec3(1.),vec3(1.32,.76,.48),gold);
	vec3 haze=mix(vec3(.037,.069,.145),vec3(.39,.55,.72),day);
	haze=mix(haze,vec3(.88,.48,.25),gold);
	float air=1.-exp(-pow(range_m*(.00167+rain*.003),1.97));
	air+=.23*smoothstep(186.,314.,range_m)*(1.-air);
	ALBEDO=mix(lit,haze,air)*(1.-.38*rain);
}
