shader_type spatial;
uniform int kind;
uniform vec3 iris_color:source_color;
varying vec2 iris;
void vertex(){
	iris=VERTEX.xy*2.;
}
void fragment(){
	float a=atan(iris.y,iris.x+.00001);
	float r=length(iris);
	float aa=clamp(fwidth(r)*.68,.012,.26);
	float top=smoothstep(-.18,.31,iris.y+.06*cos(a*6.));
	vec3 hue=iris_color;
	if(kind>=0 && kind<=2) hue=kind==2?vec3(.03,.93,.47):vec3(.03,.81,1.);
	if(kind==3 || kind==4 || kind==7 || kind==8 || kind==10 || kind==13) hue=vec3(.92,.038,.006);
	if(kind==9) hue=vec3(.12,.84,.75);
	vec3 base=kind==12?vec3(.78,.43,.09):vec3(.44,.49,.41);
	if(kind<0 || kind>=14) base=iris_color*.54;
	float spoke=sin(47.*a+3.*r)*sin(23.*a-5.*r)*(1.-smoothstep(.04,.21,aa));
	vec3 ring=mix(base,hue,top)*(.84+.35*spoke);
	bool discus=kind>=34 && kind<=39;
	float pupil=discus?.543:(kind>=19?.61:kind<0?.7:.684);
	if(discus){
		ring*=.81+.21*cos(a*3.+r*4.)+.12*spoke;
		ring+=vec3(.23,.061,.008)*smoothstep(.6,.83,r)*(1.-top);
	}
	ring+=vec3(.19,.13,.048)*exp(-abs(r-pupil-.038)*35.);
	vec3 ink=vec3(.003,.007,.012)+vec3(.008,.019,.033)*top;
	vec3 color=mix(ink,ring,smoothstep(pupil-aa,pupil+aa,r));
	color=mix(color,vec3(.009,.016,.023),smoothstep(.9-aa,.94+aa,r));
	vec3 lens=normalize(NORMAL+.24*VIEW);
	float highlight=length(lens.xy-vec2(.21,.25));
	float glint=1.-smoothstep(.023,.084+aa*.34,highlight);
	float arc=exp(-abs(length(lens.xy)-.44)*29.)*smoothstep(.29,.47,lens.y);
	if(discus) glint*=.67;
	float striae=.5+.5*sin(81.*a+6.*sin(17.*a+r*4.)+11.*r);
	float ring_mask=smoothstep(pupil,pupil+.046,r)*(1.-smoothstep(.82,.95,r));
	color*=1.+ring_mask*(striae-.5)*.51*(1.-smoothstep(.04,.16,aa));
	vec3 eye_ray=reflect(-VIEW,NORMAL);
	float strip=exp(-abs(eye_ray.y-.53)*44.)*exp(-3.7*abs(eye_ray.x+.23));
	float lid=.56+.44*smoothstep(.0,.42,.88-iris.y);
	ALBEDO=color*lid+vec3(.69,.88,1.)*(glint+.24*arc+.54*strip);
	ALBEDO+=vec3(.026,.048,.069)*smoothstep(.03,.32,eye_ray.y)*(1.-smoothstep(.55,1.,r));
	ROUGHNESS=.25;
	SPECULAR=.24;
}
