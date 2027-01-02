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
// Filter narrow fissures in screen space without growing the vein when far away.
float rock_line(float x,float width){
	float pixel=max(.00012,.61*fwidth(x));
	return (1.-smoothstep(max(0.,width-pixel),width+pixel,abs(x)))*min(1.,width/pixel);
}
vec4 stone_skin(vec3 p,int id,vec3 color,out float gloss){
	float broad=mineral_field(p*3.4);
	float chip=mineral_field(p*16.7+.48*broad);
	float aa=length(fwidth(p));
	float grit=mix(mineral_field(p*69.),.5,smoothstep(.009,.033,aa));
	float fleck=mix(mineral_field(p*239.),.5,smoothstep(.002,.012,aa));
	float dust=.43*chip+.36*grit+.21*fleck;
	float warp=.124*(broad-.5)+.025*(chip-.5)+.007*(grit-.5)+.002*(fleck-.5);
	float fold=p.y-.34*p.x+.145*p.z+warp;
	float band=mineral_field(vec3(3.4*p.x,fold*38.,p.z*5.4));
	float crest=abs(band-.49);
	float mica=smoothstep(.66,.83,grit)*smoothstep(.55,.82,fleck);
	float frost=.26+.58*chip+.41*grit+.55*fleck;
	float height=.37*chip+.23*grit+.11*fleck+.16*band;
	gloss=.76-.23*dust;
	vec3 dye=color*(.25+1.01*dust+.21*broad);
	if(id==0 || id==3){
		float polish=sin(fold*17.+2.8*broad);
		float swirl=mineral_field(vec3(p.x*5.,13.*fold+polish,p.z*9.));
		float rind=rock_line(swirl-.5,.047);
		dye*=.73+.47*swirl+.37*smoothstep(.56,.78,polish);
		dye=mix(dye,dye*vec3(1.7,1.43,1.18),rind*(id==3?.72:.21));
		height=.17*height+.14*broad+.022*rind;
		gloss=id==3?.32+.11*swirl:.5+.09*chip;
	}else if(id==6 || id==7){
		vec3 q=vec3(p.x-.32*p.y,p.y,p.z);
		vec3 axis=id==6?vec3(16.,6.,19.):vec3(31.);
		float pores=mineral_field(q*axis+.24*chip+.19*grit);
		float pin=mineral_field(q*axis*3.7+.45*grit);
		float holes=smoothstep(.47,.67,pores+.09*(pin-.5));
		float lip=smoothstep(.23,.42,pores)*(1.-smoothstep(.42,.54,pores));
		float pores2=smoothstep(.57,.77,pin)*(1.-smoothstep(.009,.025,aa));
		height+=.19*lip-.73*holes-.21*pores2;
		dye*=.91+.52*lip-.76*holes;
		dye*=1.17-.78*pores2;
		dye*=mix(vec3(.56,.46,.35),vec3(1.27,1.29,1.16),chip);
		if(id==6) dye=mix(dye,dye*vec3(.69,.48,.36),smoothstep(.51,.74,broad));
		else dye*=vec3(1.13,1.24,1.29);
		gloss=.87-.29*lip;
	}else if(id==2 || id==5){
		float layer=p.y-(id==2?.95:.087)*p.x+.11*p.z+.31*warp;
		float lamina=mineral_field(vec3(p.x*5.,layer*82.,p.z*5.5));
		float seam=rock_line(lamina-.44,.058);
		float shelf=mineral_field(vec3(p.x*4.,layer*19.,p.z*3.));
		float sliver=rock_line(shelf-.55,.043);
		dye*=.3+.79*shelf+.51*lamina-.32*seam;
		dye*=1.-.61*sliver;
		if(id==2) dye*=1.54;
		height+=.22*lamina-.26*seam-.38*sliver;
		gloss=.43+.22*seam+.19*sliver;
	}else{
		// Fracture planes steeply cross the bedding. The pale infill is
		// continuous on exposed facets and interrupted at the dark joints.
		vec3 cut=vec3(p.x-.39*p.y+.23*p.z,fold,p.z+.25*p.y);
		float flute=mineral_field(cut*vec3(31.,6.,23.)+.27*chip+.08*grit);
		float trench=rock_line(flute-.47,.077)*smoothstep(.21,.62,chip);
		float fault=mineral_field(cut*vec3(6.4,2.7,5.1)+.24*chip+.052*grit)-.48;
		float crack=rock_line(fault,.034)*smoothstep(.21,.52,broad);
		float bevel=rock_line(fault-.06,.021);
		float rake=1.-smoothstep(.02,.16,crest);
		height+=.26*flute-.23*trench-.64*crack+.11*bevel-.12*rake;
		dye*=vec3(.76,.84,.93)*(.44+.54*flute+.41*band+.39*bevel);
		dye*=1.-.65*trench-.19*rake;
		// Keep one dominant pale fault on the small stones. Larger
		// outcrops show discontinuous seams rather than repeated rings.
		float scale=id==4?1.24:(id==8?.70:1.);
		float roll=mineral_field(p*1.84+2.6);
		float inclination=id==4?-.28:.31;
		float plane=p.y+inclination*p.x+.28*p.z+warp+.26*(roll-.5);
		float vein=plane+.045*mineral_field(p*7.3)+.014*step(.0,fault);
		float course=fract(vein*.96+.01)-.5;
		float width=scale*(.005+.013*smoothstep(.29,.74,.67*chip+.33*broad+.19*(grit-.5)));
		float mineral=smoothstep(.14,.58,roll+.36*(chip-.45));
		float mother=rock_line(course,width);
		float branch=rock_line(course+.21*(broad-.41)+.047*(chip-.4),width*.47);
		float thread=fold-.17*p.x+.09*p.z+.12*roll;
		float twig=rock_line(fract(thread*1.71+.23)-.5,.009)*smoothstep(.29,.62,broad);
		float hair=rock_line(fract((fold+.78*cut.x+.28*warp)*2.51)-.5,.007)*smoothstep(.4,.71,flute);
		float vein_mask=max(max(mother,.77*branch)*(.14+.86*mineral),max(.68*twig,.63*hair));
		if(id==8) vein_mask*=smoothstep(.2,.65,broad+.12*band);
		vec3 quartz=vec3(1.,.978,.897)*(.49+.47*grit+.28*fleck);
		dye=mix(dye,quartz,vein_mask*(.71+.28*smoothstep(.09,.36,chip)));
		dye*=1.-.85*crack;
		height+=.079*vein_mask;
		gloss=.56+.19*trench+.17*crack-.24*vein_mask;
	}
	// Cleaved crystals run across the rock at a much finer scale than
	// the silhouette. Fade them once their spacing falls below a pixel.
	float chips=mineral_field(vec3((p.x-.31*p.y)*134.,fold*65.,p.z*172.)+.63*grit);
	float flakes=smoothstep(.52,.83,chips)*smoothstep(.37,.76,grit);
	float close_detail=1.-smoothstep(.004,.016,aa);
	float fresh=(id==0 || id==3?.26:1.)*close_detail;
	dye*=1.+fresh*(.83*(chips-.5)+.54*flakes);
	height+=fresh*(.051*chips+.053*flakes);
	return vec4(max(vec3(.0001),dye*frost+.095*mica),height);
}
// Retain smooth normals on water-worn edges, expose actual facets on splintered rock.
vec3 fracture_face(vec3 v,vec3 n,int id){
	if(id==0 || id==3) return n;
	vec3 flat_normal=cross(dFdx(v),dFdy(v));
	flat_normal*=inversesqrt(max(1.e-20,dot(flat_normal,flat_normal)));
	float crease=dot(n,flat_normal);
	float strength=mix(.2,.77,1.-smoothstep(.61,.98,abs(crease)));
	return normalize(mix(n,flat_normal*sign(crease),strength));
}
vec3 stone_normal(vec3 v,vec3 n,float h){
	vec3 dx=dFdx(v),dy=dFdy(v);
	vec3 a=cross(dy,n),b=cross(n,dx);
	float det=dot(dx,a);
	vec3 slope=sign(det)*(dFdx(h)*a+dFdy(h)*b)/max(abs(det),1.e-10);
	return normalize(n-slope/(1.+1.38*length(slope)));
}
