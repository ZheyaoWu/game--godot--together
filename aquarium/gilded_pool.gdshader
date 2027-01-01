shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Distances are in design units on a 248-square canvas. One revolution in 18 s.
uniform float seconds;
const vec3 TEAL=vec3(.085,.355,.353);
const vec3 GOLD=vec3(.80,.542,.212);
const vec3 PEARL=vec3(1.,.976,.85);

void glaze(inout vec4 img,vec3 dye,float coverage){
	float a=clamp(coverage,0.,1.);
	img=img*(1.-a)+vec4(dye,1.)*a;
}
float fill_at(float distance_to_edge,float aa){
	return 1.-smoothstep(-aa,aa,distance_to_edge);
}
float brush(float d,float w,float aa){
	return fill_at(abs(d)-w*.5,aa)*min(1.,w/(aa*1.2));
}
float soft(float x){
	return exp(-x*x);
}

// The fin rays travel in the same coordinates as the membrane, including
// the delayed bend in the long, forked tail.
void silk(inout vec4 img,float across,float width,float u,float rays,vec3 ink,float gleam,float aa){
	float d=abs(across)-width;
	float edge=fill_at(d,aa);
	float v=across/max(width,1.);
	float spine=cos(v*rays*PI+u*1.7);
	float vein=smoothstep(.53,1.,spine)*smoothstep(1.3,5.8,width/aa);
	vec3 tint=mix(ink,PEARL,.14+.48*u+.075*spine);
	glaze(img,tint,edge*(.93-.18*u));
	glaze(img,mix(PEARL,GOLD,.36),edge*vein*.56);
	float foil=gleam*gleam*(1.-smoothstep(.84,1.,u));
	glaze(img,vec3(1.,.72,.25),.29*soft(d/2.16)*foil);
	glaze(img,mix(GOLD,PEARL,.74*foil),brush(d,.78+.58*foil,aa)*(.79+.21*gleam));
}

// Staggered arcs follow the curve of the flank. Veil the fine strokes at
// small window sizes instead of letting them sparkle from pixel to pixel.
float scales(vec2 p,float aa){
	float row=floor(p.x/4.6);
	vec2 cell=vec2(fract(p.x/4.6)*4.6,mod(p.y+row*3.,6.)-3.);
	float arc=cell.x-3.8+.19*cell.y*cell.y;
	return brush(arc,.53,aa)*(.65+.35*cos(row*2.4+p.y*.34))*(1.-smoothstep(.58,1.4,aa));
}

void koi(inout vec4 img,float x,float r,float time,bool amber,float aa){
	float offset=amber?2.34:0.;
	float wave=time*8.+offset;
	float glide=sin(time*3.+offset);
	// Small motions at the nose travel backwards and amplify behind the hips.
	float axis=69.+2.3*glide+1.15*cos(.064*x+time*2.+offset);
	float flex=.68+3.7*smoothstep(29.,84.,x)+4.85*smoothstep(79.,132.,x);
	axis+=flex*sin(wave-.083*x+.29*glide);
	float y=r-axis;
	float v=abs(y);
	float side=smoothstep(-4.,4.,y)*2.-1.;
	vec3 ink=amber?vec3(.806,.36,.118):vec3(.035,.278,.294);
	vec3 sunlit=amber?vec3(1.,.724,.255):vec3(.145,.656,.607);
	vec3 dark=amber?vec3(.459,.172,.065):vec3(.018,.14,.196);
	float light=cos(.050*x-2.*time+offset+.89*side);
	float shine=smoothstep(.22,1.,light);
	vec3 leaf=mix(GOLD,vec3(1.,.924,.51),shine);

	// Asymmetrical, tapered streamers lifted by the caudal stroke.
	if(x>77. && x<146.){
		for(int j=0;j<2;j++){
			float s=j==0?-1.:1.;
			float u=clamp((x-77.)/(s<0.?66.:52.),0.,1.);
			float t=sin(PI*u);
			float spread=1.+u*(15.+2.65*sin(wave-8.1-u*2.3))+.9*sin(u*TAU);
			float w=(1.-u)*1.65+6.72*t*(1.+.31*sin(TAU*u-.1));
			float curl=3.9*u*u*cos(2.8*u+wave-10.);
			if(u<1.) silk(img,y-s*spread-curl,w,u,5.,ink,shine,aa);
		}
	}
	// Broad pectoral fans paddle out and fold, the ventral pair trails.
	if(x>19. && x<82.){
		float u=clamp((x-19.)/(side>0.?31.:38.),0.,1.);
		float stroke=sin(wave-1.8-2.5*u+side*.54);
		float mid=9.+u*12.+4.1*sin(PI*u)+3.*u*stroke;
		if(u<1.) silk(img,v-mid,7.05*pow(max(0.,sin(PI*u)),.82),u,5.,ink,shine,aa);
		if(x>51.){
			float f=clamp((x-51.)/27.,0.,1.);
			if(f<1.) silk(img,v-6.-7.*f-1.3*f*stroke,3.24*sin(f*PI),f,3.,ink,shine,aa);
		}
	}
	// A pair of short barbels trails from the lips.
	float tip=clamp((x-1.7)/10.8,0.,1.);
	float whisker=v-5.25-8.1*sqrt(tip)-1.24*sin(PI*tip+wave*.5)*tip;
	glaze(img,mix(GOLD,ink,.49),brush(whisker,.92,aa)*smoothstep(0.,.09,tip)*(1.-smoothstep(.63,1.,tip)));
	if(x< -6. || x>87.) return;
	// Cross section of the back. Outline, normals and inlaid marks use the
	// same radius, so the colour bands stay attached as the fish flexes.
	float shoulder=11.1+2.4*smoothstep(13.,32.,x);
	float taper=10.85*smoothstep(29.,83.,x);
	float radius=shoulder-taper;
	float front=length(vec2(min(x-14.,0.)*.79,y))-11.1;
	float d=max(front-3.*smoothstep(14.,26.,x),v-radius);
	d=max(d,x-86.);
	float width=clamp(y/radius,-1.,1.);
	float z=sqrt(max(0.,1.-width*width));
	vec3 n=normalize(vec3(min(0.,(x-14.)/14.),width,z+.001));
	float lum=dot(n,normalize(vec3(-.4,-.56,.79)));
	float tone=.13+.22*smoothstep(-.1,.03,lum)+.46*smoothstep(.51,.61,lum)+.17*smoothstep(.86,.96,lum);
	vec3 color=mix(dark,ink,tone);
	color=mix(color,sunlit,.64*tone*tone);

	// Broken islands of white enamel, with a single coloured crown.
	float edge=(amber?-y:y)+1.25*sin(x*.7+offset)+.84*sin(x*.36+.45*y);
	float spot=min(length(vec2((x-26.)*.84,edge-7.))-8.7,length(vec2((x-49.)*.78,edge+6.))-8.35);
	spot=min(spot,length(vec2(x-67.,edge-3.))-5.2);
	spot=min(spot,length(vec2((x-12.)*.77,y+1.))-(amber?6.7:5.91));
	vec3 white=mix(amber?vec3(.79,.535,.275):vec3(.31,.62,.605),PEARL,tone);
	color=mix(color,white,fill_at(spot,aa));
	float mask=smoothstep(20.,29.,x)*(1.-smoothstep(66.,80.,x));
	color=mix(color,PEARL,scales(vec2(x,y*1.15),aa)*mask*.62);
	float back=y+.82*sin(x*.22+offset);
	color=mix(color,dark,brush(back,2.9,aa)*mask*.46);
	color=mix(color,leaf,brush(back+.65,.86,aa)*mask*.95);
	// Gold-stippled lacquer and the curved gill plates.
	float gill=x-21.8+width*width*5.2;
	color=mix(color,dark,brush(gill+.8,1.37,aa)*.5);
	color=mix(color,leaf,brush(gill,.94,aa));
	float cap=length(vec2(x-11.1,y+.7))-(amber?3.73:2.81);
	color=mix(color,amber?ink:GOLD,fill_at(cap,aa));
	color=mix(color,PEARL,fill_at(length(vec2(x-9.45,y+1.7))-.84,aa)*.74);
	color=mix(color,leaf,brush(x-2.76+.059*y*y,.79,aa)*soft(y/3.9));
	float eye=length(vec2(x-10.4,v-8.25));
	color=mix(color,leaf,fill_at(eye-2.6,aa));
	color=mix(color,vec3(.042,.101,.119),fill_at(eye-1.86,aa));
	color=mix(color,PEARL,fill_at(length(vec2(x-9.88,v-7.78))-.73,aa));
	color=mix(color,PEARL,brush(y+radius*.57,1.15,aa)*.44*soft((x-32.)/16.));
	float end=1.-smoothstep(80.,86.,x);
	float halo=soft((d+.81)/2.55);
	color=mix(color,leaf,.29*halo*shine);
	glaze(img,color,fill_at(d,aa)*end);
	// A travelling rim light with a soft penumbra, not a global pulse.
	glaze(img,vec3(1.,.72,.22),.38*soft(d/3.1)*shine*end);
	glaze(img,leaf,brush(d,1.07+.71*shine,aa)*end);
	glaze(img,PEARL,brush(d+.78,.85,aa)*smoothstep(.88,.998,light)*end);
}

void spring(inout vec4 img,vec2 p,float t,float aa){
	// Phase zero is contact. Space the second crest by a short interval,
	// then leave a long still moment before the next drop.
	vec2 pool=p-vec2(0.,11.);
	float r=length(pool*vec2(1.,3.34));
	glaze(img,vec3(.31,.69,.65),.14*soft(r/24.));
	for(int i=0;i<3;i++){
		float index=float(i);
		float age=fract(t-.064*index);
		float radius=2.2+(43.-index*5.)*(1.-pow(1.-age,2.1));
		float envelope=smoothstep(0.,.049,age)*(1.-smoothstep(.22,.91,age))*(1.-.19*index);
		float angle=atan(pool.y*3.34,pool.x+.0001);
		float weight=.49+.43*cos(2.*angle-.96*index+1.22*age)+.08*cos(3.*angle+index);
		float d=(r-radius)/length(vec2(cos(angle),3.34*sin(angle)));
		glaze(img,TEAL,envelope*(.055+.72*weight)*brush(d,1.14,aa));
		glaze(img,mix(GOLD,PEARL,.42),envelope*brush(d+1.21,.84,aa)*smoothstep(.64,1.,weight));
	}
	// A warm reflection shrinks into a single point just after contact.
	float heave=smoothstep(.05,.097,t)*(1.-smoothstep(.097,.208,t));
	float crest=pool.y+heave*6.5*soft(pool.x/3.);
	glaze(img,TEAL,heave*.52*brush(crest,1.25,aa)*soft(pool.x/8.));
	glaze(img,GOLD,fill_at(length(pool+vec2(0.,9.3*heave))-1.61*heave,aa)*heave);
	// A drop hangs for a breath, stretches under gravity and folds into
	// its reflection. A soft highlight runs along the left meniscus.
	float form=t<.12 ? 1.-smoothstep(.0,.103,t):smoothstep(.173,.392,t);
	float fall=clamp((t-.60)/.40,0.,1.);
	// Contact at the bottom of the bulb, then continue through the
	// waterline at the same speed while the tip dissolves.
	float y=t<.12 ? .2+101.625*t:mix(-14.3+.95*cos(t*TAU*2.),.2,fall*fall*fall);
	float h=10.8*form;
	vec2 q=p-vec2(0.,y);
	float f=clamp((q.y+h)/(2.*max(.1,h)),0.,1.);
	float w=8.3*form*(1.-.095*(t<.12?1.:fall));
	float a=sqrt(max(.0,1.-pow(2.*f-1.,2.)));
	float b=w*a*smoothstep(-.27,.72,f);
	float d=max(abs(q.x)-b,abs(q.y)-h);
	float visible=form*fill_at(pool.y,aa);
	glaze(img,GOLD,.32*soft((pool.y-1.)/1.2)*soft(pool.x/5.1)*form);
	float u=q.x/max(1.,w);
	vec3 glass=mix(vec3(.09,.45,.464),vec3(.63,.844,.773),f);
	glass=mix(glass,PEARL,.74*soft((u+.26)*1.71)*soft((f-.41)*2.45));
	glass=mix(glass,GOLD,.82*smoothstep(.75,1.,f));
	glaze(img,glass,fill_at(d,aa)*visible);
	glaze(img,mix(GOLD,PEARL,.75*soft((f-.4)*6.)),brush(d,1.07,aa)*visible);
	glaze(img,vec3(1.),visible*brush(d+2.22,1.54,aa)*soft((f-.49)*6.)*step(q.x,0.));
	glaze(img,PEARL,visible*fill_at(length(q-vec2(2.,4.))-.97,aa));
}

void fragment(){
	vec2 p=(UV-.5)*248.;
	float aa=max(.19,.72*fwidth(p.x));
	float t=seconds*TAU/18.;
	float r=length(p);
	vec4 img=vec4(0.);
	if(r<49.) spring(img,p,fract(seconds/4.5+.46),aa);
	if(r>32. && r<115.){
		float a=atan(p.y,p.x+.00001);
		float theta=mod(a-.56+t+.061*sin(3.*t)+.32,TAU);
		float x=(mod(theta,PI)-.32)*69.;
		float fade=smoothstep(7.,75.,x)*(1.-smoothstep(182.,194.,x));
		glaze(img,TEAL,brush(r-97.,.82,aa)*.36*fade);
		glaze(img,GOLD,brush(r-94.4,.74,aa)*.61*soft((x-149.)/27.));
		float bead=length(vec2(r-97.,(x-168.)*1.4));
		glaze(img,GOLD,fill_at(bead-1.78,aa));
		glaze(img,PEARL,fill_at(bead-.86,aa));
		koi(img,x,r,t,theta>=PI,aa);
	}
	COLOR=img*COLOR.a;
}
