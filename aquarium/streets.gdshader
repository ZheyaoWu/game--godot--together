shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
uniform float sun_x;
uniform bool asphalt=false;
uniform vec4 district=vec4(0.,-21.84,0.,5.);
uniform sampler2D tree_shade : filter_linear,repeat_disable;
uniform sampler2D buildings : filter_linear,repeat_disable;
varying flat vec4 info;
varying vec3 p;
varying vec3 n;
varying vec3 local;
varying flat vec2 size;
float hash(vec2 coord){
	vec3 a=fract(coord.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	info=INSTANCE_CUSTOM;
	local=VERTEX;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	p=((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-district.xyz)/district.w;
	size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz))/district.w;
}
float tower(vec2 uv){return textureLod(buildings,(uv+vec2(160.,233.))/320.,0.).r*96.;}
float shade(vec3 pos){
	if(abs(pos.x)>159. || pos.z< -231. || pos.z>86.)return .7;
	float h=pos.y+44.;
	float cover=0.;
	vec2 dir=vec2(.23+1.19*sun_x,.62+gold*.72);
	float stride=.51;
	for(int i=0;i<9;i++){
		float y=tower(pos.xz+dir*stride)-h-stride;
		cover=max(cover,smoothstep(-.54,.78,y));
		stride*=1.64;
	}
	vec2 tc=(pos.xz+vec2(160.,233.))/320.;
	float leaf=textureLod(tree_shade,tc+dir*.0054,0.).r;
	float pool=textureLod(tree_shade,tc,0.).r;
	float dapple=hash(floor(pos.xz*8.));
	float contact=tower(pos.xz+.46)+tower(pos.xz-.46)+tower(pos.xz+vec2(.46,-.46))+tower(pos.xz+vec2(-.46,.46));
	return (1.-cover*.86)*(1.-.8*smoothstep(.1,14.,contact))*(1.-.69*pool)*(1.-leaf*(.62+.36*dapple));
}
void fragment(){
	vec2 g=p.xz;
	float dist=length(VERTEX)/district.w;
	float kind=info.w;
	float night=1.-smoothstep(.08,.89,day-.43*gold);
	float light=.45+.58*max(0.,dot(n,normalize(vec3(.23+sun_x,1.,.62))));
	vec3 base=info.rgb;
	vec3 glow=vec3(0.);
	vec2 grid=abs(mod(g-vec2(0.,29.),18.)-9.);
	if(g.y< -43. && g.y> -57.)grid.y=abs(g.y+50.);
	float edge=min(grid.x,grid.y);
	float fine=1.-smoothstep(.04,.49,length(fwidth(g)));
	float sun=1.;
	if(asphalt||kind==1.||kind==10.){
		sun=shade(p);
		if(abs(g.y+106.)<54. && abs(g.y+106.)>23.)sun*=1.-.66*(1.-smoothstep(2.4,3.2,abs(mod(g.x+36.,90.)-45.)));
		if(abs(g.y+106.)>54.)sun*=.29+.71*smoothstep(2.78,3.5,abs(mod(g.x+36.,90.)-45.));
	}
	if(asphalt){
		if(g.y< -71. && g.y> -137.)discard;
		float aa=clamp(fwidth(edge)*.6,.014,.15);
		float grit=hash(floor(g*29.));
		float patches=hash(floor(g*vec2(.27,.48)));
		float wheel=1.-smoothstep(.06,.28,abs(abs(edge-.79)-.304));
		base=vec3(.077,.087,.097)*(.96+.072*patches+fine*(.33*(grit-.5)-.12*wheel));
		float along=grid.x<grid.y?g.y:g.x;
		float lane=1.-smoothstep(.022,.033+aa,abs(edge-1.49));
		float line=1.-smoothstep(.02,.037+aa,edge);
		float clear=smoothstep(2.84,3.16,max(grid.x,grid.y));
		base=mix(base,vec3(.53,.51,.44),lane*clear);
		base=mix(base,vec3(.86,.57,.137),line*clear*step(.31,fract(along*.54)));
		float pool=exp(-.58*pow(abs(edge-1.23),2.)-.38*pow(abs(max(grid.x,grid.y)-5.83),2.));
		glow+=vec3(.29,.163,.068)*pool*night;
	}else if(kind==1.){
		vec2 curb=(.5-abs(local.xz))*size;
		float d=min(min(curb.x,curb.y),curb.x+curb.y-.48);
		if(d<0.)discard;
		vec2 f=vec2(g.x*.92,g.y*1.84);
		f.x+=.5*mod(floor(f.y),2.);
		vec2 seam=abs(fract(f)-.5);
		float joint=smoothstep(.46,.499,max(seam.x,seam.y));
		float strip=step(d,.144);
		base=mix(vec3(.283,.274,.25)*(.9+.19*hash(floor(f))-.43*fine*joint),vec3(.51,.478,.414),strip);
		base*=.62+.38*smoothstep(.12,.36,d)+strip*.23;
		base*=1.-.27*fine*step(.946,fract(2.7*(g.x+g.y)))*strip;
	}else if(kind==2.){
		float span=abs(n.z)>.5?g.x:g.y;
		float idx=hash(floor(vec2(span*.67,g.y*.67+g.x*.15)));
		float blind=step(.86,fract((local.y+.5)*13.));
		float reveal=smoothstep(.11,.46,abs(local.y));
		base=mix(vec3(.022,.058,.067),vec3(.16,.235,.257),smoothstep(-.21,.4,local.y));
		vec3 reflected=reflect(normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz),n);
		float horizon=smoothstep(.037,.22,reflected.y+.096*sin(14.*reflected.x+9.*reflected.z));
		base=mix(base,vec3(.38,.49,.55),.48*horizon);
		base*=.57+.57*idx-.31*reveal+.09*blind;
		glow=vec3(.87,.5,.22)*night*(.23+.77*idx)*(1.-reveal)*(.55+.45*blind);
	}else if(kind==3.)glow=base*(night+.09);
	else if(kind>=4. && kind<10.){
		float k=mod(kind-4.,3.);
		float phase=mod(TIME+(kind>=7.?7.:0.),14.);
		float signal_state=phase<5.4?2.:(phase<6.4?1.:0.);
		float lens=1.-smoothstep(.4,.5,length(local.xy));
		glow=(k==0.?vec3(1.,.013,.003):k==1.?vec3(1.,.46,.009):vec3(.007,1.,.45))*lens*(k==signal_state?2.3:.035);
		base*=.23;
	}
	vec3 c=base*light*(vec3(.045,.065,.113)+day*mix(vec3(.29,.38,.52),vec3(1.08,.984,.86),sun));
	c*=mix(vec3(1.),vec3(1.34,.762,.52),gold);
	if(asphalt||kind==1.)c=mix(c,c*.65+vec3(.04,.062,.086)*day,rain);
	c+=glow*(1.-.47*quiet);
	vec3 haze=mix(vec3(.055,.078,.19),vec3(.54,.685,.78),day);
	ALBEDO=mix(c,haze,min(.94,.61*smoothstep(68.,485.,dist)+.19*rain+.014*quiet));
}
