shader_type spatial;
uniform bool silt=false;
uniform vec3 herb : source_color;
varying vec3 p;
float seed2(vec2 v){
	vec3 a=fract(v.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float fb(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(seed2(i),seed2(i+vec2(1.,0.)),f.x),mix(seed2(i+vec2(0.,1.)),seed2(i+1.),f.x),f.y);
}

float hash(vec2 point){return fract(sin(dot(point,vec2(62.9,117.2)))*43758.54);}
void vertex(){p=VERTEX;}
void fragment(){
	vec2 grid=p.xz*24.+.21*sin(p.zx*12.);
	float g=0.;
	float d=9.;
	vec2 local=vec2(0.);
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 offset=vec2(float(i),float(j));
			vec2 id=floor(grid)+offset;
			vec2 cell=fract(grid)-offset-.5-.74*(vec2(hash(id),hash(id+13.))-.5);
			float r=length(cell*vec2(1.,1.24));
			if(r<d){d=r;local=cell;g=hash(id+37.);}
		}
	}
	float detail=1.-smoothstep(.24,.95,length(fwidth(grid)));
	float pebble=(1.-smoothstep(.26,.53,d+.08*g))*detail;
	pebble*=.48+.46*sin(p.x*4.+sin(p.z*9.))*cos(p.z*5.);
	g=mix(.5,g,detail);
	float shade=sin(p.x*1.8+p.z)*cos(p.z*2.1)+sin(p.z*.86+p.x);
	vec3 sand=mix(vec3(.32,.24,.14),vec3(.69,.54,.31),clamp(.47+.13*shade+.17*g,0.,1.));
	vec3 moss=mix(vec3(.085,.19,.026),vec3(.34,.47,.084),.55+.18*shade);
	vec2 q=p.xz*4.7+sin(p.zx*2.3+TIME*.55);
	float caustic=pow(max(0.,1.-abs(sin(q.x+TIME)+cos(q.y-TIME*.69))),5.);
	vec3 base=mix(sand,moss,smoothstep(.19,.55,p.y+.07*shade));
	ALBEDO=mix(base*vec3(.49,.87,.88)+vec3(.14,.24,.19)*caustic,base,smoothstep(-.35,.03,p.y))*(.85+.21*g);
	float moisture=1.-smoothstep(.01,.24,p.y+.056*shade);
	vec3 stones=mix(vec3(.122,.095,.072),vec3(.51,.45,.37),g);
	stones*=1.-.82*d*d-.29*local.y;
	ALBEDO=mix(ALBEDO,stones+caustic*vec3(.12,.19,.13),pebble*moisture*.71);
	float grit=hash(floor(p.xz*146.));
	ALBEDO*=.81-.19*moisture*(1.-pebble)*detail+.14*(grit-.5)*detail;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(local.x,0.,local.y)*.73*pebble*moisture);
	ROUGHNESS=.93-.49*moisture;
	if(silt){
		float ripple=sin(32.*p.z+4.*p.x+2.*sin(3.*p.x+p.z)+shade);
		float shoal=smoothstep(-.6,1.1,shade+.3*ripple);
		vec3 loess=mix(vec3(.23,.138,.068),vec3(.49,.344,.174),shoal);
		loess*=.91+.07*ripple*detail+.11*(grit-.5)*detail;
		float dry=smoothstep(.19,.68,p.y+.08*shade);
		ALBEDO=mix(ALBEDO,mix(vec3(.274,.195,.058),vec3(.152,.209,.042),.5+.21*shade)*(.95+.15*grit),dry);
		ALBEDO=mix(ALBEDO,loess+.087*caustic,moisture*(.46+.34*shoal));
		ROUGHNESS=.86;
	}
	if(p.y>.01){
		vec2 q0=p.xz+.27*p.y;
		float patches=fb(q0*.39)+.44*fb(q0*1.43)+.24*fb(q0*5.);
		float fine=fb(q0*39.);
		float soil=fb(q0*9.)*.47+fine*.53;
		float wear=1.-smoothstep(.34,.96,abs(UV.x)+.32*(patches-.81)+.27*(soil-.5));
		float crowd=smoothstep(.47,1.17,patches+.49*(soil-.5))*(1.-wear);
		vec3 loam=mix(vec3(.12,.072,.042),vec3(.36,.263,.148),clamp(patches*.53+.39*wear,0.,1.));
		vec3 coat=mix(loam,herb*(.51+.62*patches),crowd);
		coat*=.65+.71*soil+.24*(fine-.5);
		coat=mix(coat,stones,pebble*(.29+.41*wear));
		float fade=smoothstep(.03,.43,p.y);
		ALBEDO=mix(ALBEDO,coat,fade);
		ROUGHNESS=mix(ROUGHNESS,.89,fade);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(fine-.5,0.,soil-.5)*.46*fade*detail);
	}
}
