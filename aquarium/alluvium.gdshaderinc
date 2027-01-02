// Coordinates in millimetres. Two graded fractions share the same
// bank map, but every fragment keeps the colour of its own mineral.
vec2 sediment_hash(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.xx+h.yz)*h.zy);
}
float silt(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(sediment_hash(i).x,sediment_hash(i+vec2(1,0)).x,f.x),
		mix(sediment_hash(i+vec2(0,1)).x,sediment_hash(i+1.).x,f.x),f.y);
}
// RGB reflectance, A local relief in mm. Narrow dark contact seams
// and off-centre crowns distinguish fired clay from chipped quartz.
vec4 sediment(vec2 mm,int id,vec3 tone,out float matte){
	if(id==5) tone=vec3(.078,.059,.048);
	if(id==3) tone=vec3(.034,.042,.051);
	float size=1.53;
	if(id==1) size=1.98;
	if(id==2) size=1.17;
	if(id==3) size=1.74;
	if(id==4) size=.78;
	if(id==5) size=2.56;
	float clay=float(id==5);
	float scale=max(length(dFdx(mm)),length(dFdy(mm)));
	float drift=silt(mm*.014);
	float bar=silt(mm*vec2(.046,.083)+drift*1.7);
	float warp=drift-.5;
	vec2 g=mm/size+vec2(warp,bar-.5)*1.84;
	float detail=1.-smoothstep(.51,1.63,scale/size);
	float micro=1.-smoothstep(.08,.63,scale/size);
	// When the grains fall below a pixel, retain low-frequency
	// deposits and fade the seeds rather than sparkling at distance.
	float fines=mix(.5,silt(g*3.71),micro);
	float fleck=mix(.5,silt(g*.54),1.-smoothstep(.65,3.2,scale/size));
	float beds=mix(.5,silt(g*.16),1.-smoothstep(2.,9.,scale/size));
	float edges=2.;
	float next=2.;
	vec2 rnd=vec2(.5);
	vec2 nearest=vec2(0.);
	if(detail>.001){
		vec2 cell=floor(g);
		vec2 f=fract(g);
		for(int i=-1;i<=1;i++){
			for(int j=-1;j<=1;j++){
				vec2 off=vec2(float(i),float(j));
				vec2 jitter=sediment_hash(cell+off);
				vec2 seed=sediment_hash(cell+off+39.1);
				vec2 v=f-off-.5-(jitter-.5)*mix(.81,.56,clay);
				vec2 a=v+v.yx*vec2(1.,-1.)*(seed.x-.5)*1.4;
				a.x*=mix(.72+.51*jitter.x,1.,clay);
				float r=mix(.75+.52*seed.x,.87+.24*seed.x,clay);
				float d=mix(.65*dot(a,a)+.35*max(a.x*a.x,a.y*a.y),dot(v,v),clay)*r*r;
				if(d<edges){next=edges; edges=d; rnd=seed; nearest=v;}
				else next=min(next,d);
			}
		}
	}
	float roundness=sqrt(max(0.,edges));
	float seam=smoothstep(.0,.22,(next-edges)*1.36);
	float crown=mix(.47*seam+.53*(1.-smoothstep(.14,.71,roundness)),
		(1.-smoothstep(.18,.6,roundness))*(.54+.46*seam),clay);
	float sparkle=step(.953,rnd.y);
	vec3 chips=tone*(.66+.57*rnd.x+.18*rnd.y);
	if(id==0){
		if(rnd.y<.095) chips=vec3(.235,.165,.112);
		else if(rnd.y>.76) chips=vec3(.86,.77,.61);
		else chips=mix(chips,vec3(.35,.29,.235),.34);
	}else if(id==1){
		if(rnd.y<.19) chips=vec3(.074,.041,.029);
		else if(rnd.y>.84) chips=vec3(.51,.284,.143);
		else chips*=vec3(1.,1.09,1.21);
	}else if(id==2){
		chips=mix(chips,vec3(.84,.57,.25),.45);
		if(rnd.y>.78) chips=vec3(.96,.79,.48);
		if(rnd.y<.08) chips=vec3(.35,.17,.061);
	}else if(id==3){
		chips*=.46+1.27*rnd.y;
		if(rnd.y>.942) chips=vec3(.57,.294,.059)*(.53+.55*rnd.x);
	}else if(id==4){
		chips=mix(chips,vec3(.92,.867,.747),.56);
		if(rnd.y<.16) chips=vec3(.59,.497,.362);
	}else{
		chips*=.69+.57*rnd.y;
		sparkle=0.;
	}
	float slope=clamp(dot(nearest,vec2(.36,.55)),-.27,.27);
	vec3 grain=chips*(mix(.43,.19,clay)+(.78+.45*clay)*crown-.69*slope);
	vec3 average=tone*.83;
	if(id==0) average=vec3(.535,.389,.247);
	if(id==1) average=vec3(.218,.104,.062);
	if(id==2) average=vec3(.714,.419,.129);
	if(id==3) average=vec3(.046,.04,.033);
	if(id==5) average*=.78;
	vec3 result=mix(average,grain,detail);
	result*=1.+.36*warp+.27*(bar-.5)+.48*(fleck-.5)+.32*(beds-.5)+.34*(fines-.5);
	matte=mix(.78,.94,clay)-detail*(.22*sparkle+.13*(rnd.x-.5))-.08*bar;
	return vec4(max(result,vec3(.001)),size*(detail*crown*(.25+.18*clay)+.12*fines+.18*bar));
}
vec3 grain_normal(vec3 v,vec3 n,float h){
	vec3 dx=dFdx(v),dy=dFdy(v);
	vec3 a=cross(dy,n),b=cross(n,dx);
	float det=dot(dx,a);
	vec3 slope=sign(det)*(dFdx(h)*a+dFdy(h)*b)/max(1e-10,abs(det));
	return normalize(n-slope/(1.+length(slope)*1.65));
}

// A continuous warped shoreline plus a discrete scatter of mineral grains.
// Offset toward higher neighbours so coarse grains spill down a slope.
vec2 wash_shift(vec2 mm, vec2 downhill){
	vec2 p=mm*.054;
	float scale=max(length(dFdx(mm)),length(dFdy(mm)));
	vec2 grain_cell=floor(mm*.62+.38*vec2(silt(p),silt(p.yx)));
	vec2 seed=sediment_hash(grain_cell)-.5;
	vec2 drift=vec2(silt(p*.41),silt(p.yx*.46+8.))-.5;
	vec2 grit=vec2(silt(p*2.1),silt(p.yx*2.4+3.))-.5;
	float coarse=1.-smoothstep(1.3,5.2,scale);
	// Outliers travel farther in small pockets, leaving the centre of
	// even a one-cell path legible. Keep broad clusters at a distance.
	vec2 pocket=sediment_hash(floor(mm*.155+drift))-.5;
	float tail=smoothstep(.31,.5,max(abs(seed.x),abs(seed.y)));
	float toss=(.45+.75*tail)*coarse+.08;
	return drift*.64+grit*.39+pocket*.22+seed*toss-downhill*(.41+.62*seed.x);
}
int shoreline(sampler2D field_map,vec2 size,vec2 coord,vec2 delta,int fallback){
	vec2 corner=floor(coord+delta);
	vec2 uv=fract(coord+delta);
	float votes[6]=float[6](0.,0.,0.,0.,0.,0.);
	float best=0.;
	int winner=fallback;
	for(int i=0;i<4;i++){
		vec2 off=vec2(float(i%2),float(i/2));
		ivec2 pixel=ivec2(clamp(corner+off,vec2(0.),size-1.));
		int id=int(texelFetch(field_map,pixel,0).r*255.+.5)-1;
		if(id<0 || id>5) continue;
		vec2 a=1.-abs(off-uv);
		votes[id]+=a.x*a.y;
		if(votes[id]>best){winner=id;best=votes[id];}
	}
	return winner;
}
