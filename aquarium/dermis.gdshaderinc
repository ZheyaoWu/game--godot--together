// Bind coordinates keep the gill cover and enamel attached during a tail stroke.
varying vec3 dermis;
varying float separation;
float fish_relief(inout vec3 pos,inout vec3 normal,bool body_mesh,vec2 fan_uv,float slit,float beat,float fins){
	float gap_to_gill=pos.x-slit;
	if(body_mesh){
		float flank=smoothstep(.014,.062,abs(pos.z));
		float cover=flank*exp(-abs(gap_to_gill-.012)*50.);
		float breath=.79+.21*sin(TIME*4.3+beat*.22+pos.y*7.);
		pos.z+=sign(pos.z)*cover*breath*.006;
		normal=normalize(normal+vec3(.17*cover*sign(gap_to_gill-.012),0.,0.));
	}else{
		float span=clamp(fan_uv.x,0.,1.);
		float rib=cos(fan_uv.y*fins*6.283+.36*sin(span*6.));
		pos+=normal*span*(.0022*rib+.0032*sin(span*8.-beat+fan_uv.y*13.));
	}
	return gap_to_gill;
}
float scale_seed(vec2 sc_coord){
	vec3 q=fract(sc_coord.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
void wet_skin(inout vec3 pigment_rgb,inout vec3 norm_v,inout float polish,inout vec3 glow,
		vec3 eye,vec3 view_position,vec3 lamp,vec3 incident,bool trunk,vec2 fin_uv,vec2 pitch,float fins){
	vec3 n=faceforward(norm_v,-eye,norm_v);
	float facing=clamp(dot(eye,n),0.,1.);
	vec2 g=dermis.xy*pitch;
	g.y+=.21*sin(dermis.x*6.)+.17*dermis.x;
	float aa=length(fwidth(g));
	float detail=1.-smoothstep(.19,.79,aa);
	g.x+=.5*mod(floor(g.y),2.);
	vec2 cell=fract(g)-.5;
	float seed=scale_seed(floor(g));
	float crest=cell.x+.298-.94*cell.y*cell.y;
	float lift=exp(-abs(crest)*13.)*(1.-smoothstep(.31,.5,abs(cell.y)));
	float coat=smoothstep(-.63,-.42,dermis.x)*(1.-smoothstep(.134,.285,dermis.x));
	float width=min(.13,.42*aa);
	float arc=(1.-smoothstep(.006,.048+width,abs(crest+.072)))*(.048/(.048+width));
	// Translucent trailing edge and nested growth rings below each scale.
	float crescent=1.-smoothstep(.04,.24,abs(crest-.104));
	float rings=.5+.5*cos(38.*crest+seed*3.);
	float ridges=(rings-.5)*crescent*(1.-smoothstep(.045,.2,aa));
	float margin=(1.-smoothstep(.17,.46,abs(cell.y)))*coat*detail;
	float seam=exp(-abs(separation)*192.);
	float ribs=fin_uv.y*fins+.092*sin(5.*fin_uv.x);
	float ray=1.-smoothstep(.02,.12,abs(fract(ribs+.5)-.5));
	float tip=smoothstep(.12,.98,fin_uv.x);
	float fine=1.-smoothstep(.1,.55,fwidth(ribs));
	float relief=trunk?(.0018*lift-.00054*arc)*coat*detail+.0017*exp(-abs(separation-.012)*92.):.00092*ray*fine;
	vec3 a=dFdx(view_position),b=dFdy(view_position);
	vec3 dx=cross(b,n),dy=cross(n,a);
	float det=dot(a,dx);
	float unit=length(a)/max(.00001,length(dFdx(dermis)));
	vec3 gradient=sign(det)*(dx*dFdx(relief)+dy*dFdy(relief))*unit/max(abs(det),1.e-10);
	n=normalize(n-clamp(gradient,vec3(-.105),vec3(.105)));
	vec3 halfdir=normalize(eye+lamp+vec3(.00001));
	float spec=clamp(dot(n,halfdir),0.,1.);
	float key=max(0.,dot(n,lamp));
	float rim=pow(1.-facing,3.);
	vec2 pores=dermis.xy*137.;
	float mottled=(scale_seed(floor(pores))-.5)*(1.-smoothstep(.18,.78,length(fwidth(pores))));
	if(trunk){
		float flank=smoothstep(.02,.07,abs(dermis.z));
		float iridescence=clamp(.68*(1.-facing)+.32*(1.-key)+.12*seed,0.,1.);
		vec3 sheen=mix(vec3(.81,.72,.47),vec3(.31,.65,.84),iridescence);
		pigment_rgb*=.84+.085*key+.13*detail*coat*(seed-.5+lift-arc)+.062*mottled*detail;
		pigment_rgb*=1.+margin*(.082*crescent+.124*ridges-.059*(1.-crescent));
		pigment_rgb+=margin*lift*sheen*(.016+.028*key);
		pigment_rgb*=1.-.33*seam*flank-.23*rim;
		pigment_rgb=mix(pigment_rgb,vec3(dot(pigment_rgb,vec3(.24,.67,.09))),.092);
		polish=clamp(polish*.71+.07+.07*(seed-.5)*detail,.26,.64);
		glow*=.78;
		glow+=incident*sheen*(.091*pow(spec,14.)+.146*pow(spec,36.)*(.41+lift*detail)+.053*rim)*(.36+.64*coat);
	}else{
		pigment_rgb*=.75+.14*ray*fine+.076*tip;
		float branches=abs(fract(2.*ribs+.14*sin(6.2*fin_uv.x))-.5);
		float split=tip*(1.-smoothstep(.01,.14,branches))*fine;
		pigment_rgb*=1.+.125*split-.068*tip*(1.-ray*fine);
		glow+=incident*(.057*ray+.031*(1.-smoothstep(.01,.12,branches))*tip)*fine;
		polish=.55+.17*tip;
	}
	norm_v=n;
}
