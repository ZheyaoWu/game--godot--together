// Coordinates in metres on the window plane. Positive Y points up.
uniform int vista=0;
uniform float lightness=1.;
uniform float dusk=0.;
uniform float motion=0.;
uniform float seed_offset=0.;
uniform float sun_x=-7.;

float rnd(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float soft(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rnd(i),rnd(i+vec2(1,0)),f.x),mix(rnd(i+vec2(0,1)),rnd(i+1.),f.x),f.y);
}
float detail(vec2 p){
	return soft(p)*.55+soft(p*2.08)*.26+soft(p*4.12)*.13+soft(p*8.35)*.06;
}
float cloud(vec2 p){
	vec2 q=vec2(p.x*.53-motion*.025+seed_offset,p.y*1.07+motion*.0018);
	return detail(q)+.06*soft(q*14.)-.094*abs(p.y-4.86);
}
vec3 skyline(vec2 p,vec3 sky){
	vec3 color=sky;
	for(int i=0;i<3;i++){
		float layer=float(i);
		float x=p.x/(.54+layer*.34)+layer*26.;
		float id=floor(x);
		float w=fract(x);
		float h=1.35-layer*.78+rnd(vec2(id,layer))*2.36;
		h+=.31*step(.28,w)*step(w,.75)*step(.5,rnd(vec2(id,7.)));
		float mask=(1.-smoothstep(h-.04,h+.04,p.y))*smoothstep(.02,.055,w);
		vec3 base=mix(vec3(.019,.027,.081),vec3(.17,.34,.50),lightness);
		base*=.55+.55*rnd(vec2(id,9.))+.38*step(w,.26);
		vec2 glass=vec2(w*7.,p.y*5.);
		float pane=step(.37,fract(glass.x))*step(.42,fract(glass.y));
		float lit=step(.61,rnd(floor(glass)+vec2(id*7.,layer)));
		base+=pane*mix(vec3(.95,.53,.15)*lit,vec3(.09,.15,.17),lightness);
		color=mix(color,mix(base,sky,.61-layer*.25),mask);
	}
	return color;
}
vec3 sea(vec2 p,vec3 sky){
	float d=max(0.,3.04-p.y);
	float z=1./(.44+d*.5);
	vec2 q=vec2(p.x*.85,z*25.);
	float wave=detail(q+vec2(.18,-.81)*motion);
	float crest=soft(q*vec2(2.,3.2)+wave*4.+vec2(-.27,-motion*1.55));
	vec3 water=mix(vec3(.028,.21,.40),vec3(.025,.73,.65),smoothstep(.0,4.2,d));
	water*=.55+.82*wave;
	water=mix(vec3(.007,.022,.086),water,lightness);
	water+=smoothstep(.72,.96,crest)*vec3(.37,.69,.74)*(.18+.82*lightness);
	float path=exp(-abs(p.x-sun_x+wave-.5)*1.23);
	water+=path*vec3(1.,.77,.48)*smoothstep(.48,.78,crest);
	return mix(sky,water,smoothstep(.0,.055,d));
}
vec3 forest(vec2 p,vec3 sky){
	vec3 col=mix(vec3(.014,.032,.072),vec3(.32,.58,.35),lightness);
	col=mix(col,sky,.21+.18*soft(p));
	for(int i=0;i<4;i++){
		float l=float(i);
		float blur=.025+.049*abs(l-2.);
		float x=p.x/(1.06+.59*l)+l*12.;
		float id=floor(x);
		float r=rnd(vec2(id,l));
		float wind=sin(motion*.68+r*19.+p.y*.56)*.025+sin(motion*.97+p.x)*.012;
		float a=fract(x)-.31-.33*r+wind*max(0.,p.y)*.32+(r-.5)*p.y*.046;
		float width=(.047+.068*r)*(1.-.055*p.y);
		float trunk=1.-smoothstep(width-blur*.4,width+blur*.4,abs(a));
		float b=abs(p.y-(2.+r*3.)-abs(a)*3.);
		trunk=max(trunk,(1.-smoothstep(.02,.12+blur,b))*(1.-smoothstep(.001,.34,abs(a))));
		vec3 bark=vec3(.19,.105,.054)*(.45+.48*soft(vec2(a*56.,p.y))+max(0.,-a*7.));
		vec2 uv=p*vec2(1.2,1.7)+l*11.+vec2(wind*3.,wind);
		float leaves=detail(uv)+.12*soft(uv*16.)+.19*cos(p.y*1.7+l+soft(uv*.36)*5.3)+.12*smoothstep(2.8,5.1,p.y);
		float cover=smoothstep(.59-blur,.68+blur,leaves);
		vec3 green=mix(vec3(.022,.113,.065),vec3(.32,.63,.10),smoothstep(.47,.96,leaves+.12*soft(uv*6.)));
		vec3 layer=mix(bark,green,cover)*(.09+.91*lightness);
		col=mix(col,layer,max(trunk,cover)*(.41+.17*l));
	}
	for(int i=0;i<18;i++){
		float k=float(i);
		float r=rnd(vec2(k,1.2));
		float t=motion*(.34+.53*r)+k*12.3;
		vec2 center=vec2(mod(k*7.83+.33*t+sin(t*1.6)*.72,22.)-11.,7.-mod(t,9.));
		vec2 v=p-center;
		float a=t*2.2;
		v=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
		float mask=1.-smoothstep(.041,.086+.104*r,length(v*vec2(1.,2.4+sin(t*3.))));
		col=mix(col,mix(vec3(.67,.78,.14),vec3(.98,.43,.08),r)*(.22+.78*lightness),mask*.84);
	}
	return col;
}
vec3 landscape(vec2 p){
	float haze=1.-smoothstep(1.9,7.,p.y);
	vec3 day=mix(vec3(.085,.42,.87),vec3(.95,.90,.71),haze);
	vec3 dark=mix(vec3(.015,.019,.092),vec3(.14,.108,.26),haze);
	vec2 cell=p*6.;
	dark+=step(.94,rnd(floor(cell)))*(1.-smoothstep(.01,.115,length(fract(cell)-.5)))*.85;
	vec3 sky=mix(dark,day,lightness);
	sky=mix(sky,mix(vec3(.42,.14,.26),vec3(1.,.52,.17),haze),dusk*.82);
	float d=length(p-vec2(sun_x,4.94-dusk*.86));
	sky+=vec3(1.,.81,.48)*(.46*exp(-d*1.67)+1.-smoothstep(.35,.39,d));
	float c=cloud(p);
	float edge=clamp(.58+3.7*(c-cloud(p+vec2(-.11,.16))),0.,1.);
	vec3 cotton=mix(vec3(.39,.58,.76),vec3(1.,.99,.91),edge);
	cotton=mix(cotton,vec3(1.,.54,.34),dusk*.55);
	sky=mix(sky,cotton*(.095+.905*lightness),smoothstep(.445,.61,c));
	if(vista==1) sky=skyline(p,sky);
	if(vista==2) sky=sea(p,sky);
	if(vista==3) sky=forest(p,sky);
	return sky;
}
