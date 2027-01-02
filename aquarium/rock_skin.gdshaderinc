// Sample in object space. The same seam can cross the chipped crown
// and both faces of a slab without a UV cut or an obvious repeat.
float mineral_hash(vec3 p){
	p=fract(p*vec3(.1087,.1631,.1471));
	p+=dot(p,p.zxy+32.71);
	return fract((p.x+p.z)*p.y);
}
float mineral_field(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec3 x=vec3(1.,0.,0.),y=x.zxy,z=x.yzx;
	return mix(mix(mix(mineral_hash(i),mineral_hash(i+x),f.x),
		mix(mineral_hash(i+y),mineral_hash(i+x+y),f.x),f.y),
		mix(mix(mineral_hash(i+z),mineral_hash(i+x+z),f.x),
		mix(mineral_hash(i+y+z),mineral_hash(i+1.),f.x),f.y),f.z);
}
vec4 stone_skin(vec3 p,int id,vec3 color,out float gloss){
	float broad=mineral_field(p*3.4);
	float chip=mineral_field(p*16.7+.48*broad);
	float aa=length(fwidth(p));
	float grit=mix(mineral_field(p*68.),.5,smoothstep(.007,.035,aa));
	float fleck=mix(mineral_field(p*229.),.5,smoothstep(.002,.011,aa));
	float dust=.43*chip+.36*grit+.21*fleck;
	float plane=p.y-.29*p.x+.17*p.z;
	float fold=plane+.122*broad+.032*chip+.009*(grit-.5);
	float band=mineral_field(vec3(3.4*p.x,fold*38.,p.z*5.4));
	float split=abs(mineral_field(vec3(p.x*8.6-p.y*2.1,fold*3.6,p.z*7.4)+.13*chip)-.47);
	float crack=(1.-smoothstep(.0,.064+min(.12,fwidth(split)),split))*smoothstep(.24,.67,chip);
	float mica=smoothstep(.73,.87,grit)*smoothstep(.6,.91,fleck);
	float patina=.5+.44*broad+.43*dust;
	float height=.33*chip+.17*grit+.10*fleck+.19*band-.39*crack;
	gloss=.79-.18*dust;
	vec3 dye=color*(.41+1.02*dust+.2*broad);
	if(id==0 || id==3){
		float polish=sin(fold*17.+2.8*broad);
		dye=mix(dye,dye*vec3(1.36,1.26,1.12),smoothstep(.67,1.,polish));
		height=.12*height+.14*broad;
		gloss=id==3?.39:.56;
	}else if(id==6 || id==7){
		vec3 size=id==6?vec3(22.,9.,24.):vec3(41.);
		float pores=mineral_field(vec3(p.x-.32*p.y,p.y,p.z)*size+.45*grit);
		float holes=smoothstep(.48,.74,pores);
		float lip=smoothstep(.32,.44,pores)*(1.-smoothstep(.44,.57,pores));
		height+=.15*lip-.65*holes;
		dye*=.92+.39*lip-.68*holes;
		dye*=mix(vec3(.68,.59,.53),vec3(1.17,1.18,1.1),chip);
		gloss=.91-.12*lip;
	}else if(id==2 || id==5){
		float seam=smoothstep(.63,.83,band);
		float sliver=mineral_field(vec3(p.x*5.,fold*94.,p.z*4.));
		dye*=.63+.42*sliver+.41*band-.56*seam;
		height+=.21*sliver-.36*seam;
		gloss=.66+.18*seam;
	}else{
		float line=abs(mineral_field(vec3(1.65*p.x,3.56*fold,1.72*p.z)+.11*chip)-.52);
		float w=id==4?.051:.024;
		float seam=(1.-smoothstep(w*.22,w+min(.08,fwidth(line)),line))*smoothstep(.17,.59,broad+.11*grit);
		dye=mix(dye*(.69+.54*band),vec3(.72,.69,.613)*patina,seam*(id==4?.78:.59));
		height+=.16*seam;
		gloss-=.17*seam;
	}
	dye*=patina*(1.-.68*crack);
	return vec4(dye+.084*mica,height);
}
vec3 stone_normal(vec3 v,vec3 n,float h){
	vec3 dx=dFdx(v),dy=dFdy(v);
	vec3 a=cross(dy,n),b=cross(n,dx);
	float det=dot(dx,a);
	vec3 slope=sign(det)*(dFdx(h)*a+dFdy(h)*b)/max(abs(det),1.e-10);
	return normalize(n-slope/(1.+1.38*length(slope)));
}
