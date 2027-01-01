shader_type spatial;
render_mode cull_disabled;
#include "swim.gdshaderinc"
#include "pearl.gdshaderinc"
uniform bool adult_dam=false;
float clay_grain(vec2 coord){
 vec2 g=coord*147.;
 vec3 h=fract(floor(g).xyx*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 return (fract((h.x+h.y)*h.z)-.5)*(1.-smoothstep(.3,1.,length(fwidth(g))));
}
void fragment(){
	vec2 p=pigment;
	float x=p.x,y=p.y;
	vec2 offset=vec2(individual,individual*.43);
	float mottled=stipple(p*38.+offset);
	float noise=stipple(p*16.+offset);
	float grit=clay_grain(p);
	float zone=smoothstep(-.52,-.395,x)*(1.-smoothstep(.145,.27,x));
	float flank=1.-smoothstep(.086,.225,x);
	float spine=smoothstep(.022,.134,y);
	float breast=1.-smoothstep(-.121,-.007,y);
	float shoulder=blot(p,vec2(.114,.026),vec2(.147,.093));
	float rear=1.-smoothstep(-.097,.006,x+.045*(noise-.5)-.19*y);
	float mid=smoothstep(-.078,.028,y);
	vec3 pearl=vec3(.63,.58,.463);
	vec3 silver=mix(vec3(.228,.233,.183),pearl,breast);
	vec3 dark=vec3(.004,.007,.013);
	vec3 c=silver;
	vec3 face=vec3(.12,.56,.67);
	vec3 angle=vec3(.16,.21,.8);
	float mirror=.14*zone;
	float seam=0.;
	if(pattern==0){
		float fire=max(blot(p,vec2(-.298,.026),vec2(.082,.052)),blot(p,vec2(.028,-.014),vec2(.072,.066)));
		c=mix(c,vec3(.018,.219,.231),flank*(.25+.6*noise));
		c=mix(c,accent,smoothstep(.18,.87,fire+.35*(mottled-.5)));
		c=mix(c,dark,max(blot(p,vec2(-.155,.043),vec2(.038,.042)),blot(p,vec2(-.368,.0),vec2(.032,.035))));
		mirror=.48*zone*(1.-fire)*noise;
	}else if(pattern==1||pattern==14){
		float tux=1.-smoothstep(-.026,.024,x-.24*y+.019*mottled+(pattern==14?-.061:.012));
		c=mix(c,pattern==14?dark:vec3(.009,.014,.04),tux);
		face=vec3(.26,.65,.83);
		mirror=(.21*zone+.32*shoulder)*(1.-.86*tux);
	}else if(pattern==2||pattern==11){
		float u=clamp((x+.385)*1.94,0.,1.);
		float wedge=abs(y-.007+.034*u+.014*(noise-.5));
		float band=(1.-smoothstep(.028*u,.074*u+.005,wedge))*smoothstep(.0,.14,u)*(1.-smoothstep(.81,1.,u));
		c=mix(c,vec3(.13,.185,.228),flank);
		c=mix(c,vec3(.004,.013,.056),band);
		face=pattern==11?vec3(.035,.47,.94):vec3(.284,.71,.53);
		mirror=(.53*zone+.24*shoulder)*(.32+.68*mid)*(1.-.6*band);
	}else if(pattern==3||pattern==5){
		bool violet=pattern==3;
		float field=1.-smoothstep(-.119,.175,x+.032*noise);
		c=mix(c,vec3(.058,.213,.184),shoulder*.69);
		c=mix(c,violet?vec3(.004,.008,.043):vec3(.008,.033,.123),violet?field:1.-smoothstep(.165,.403,x));
		face=mix(violet?vec3(.023,.126,.92):vec3(.018,.32,.88),vec3(.036,.72,.62),shoulder);
		angle=mix(violet?vec3(.147,.042,.61):vec3(.017,.68,.94),vec3(.36,.76,.68),shoulder);
		mirror=(violet?.77:.86)*zone*(.09+.91*mid)+.18*shoulder;
	}else if(pattern==4||pattern==13){
		bool rose=pattern==4;
		c=mix(c,rose?vec3(.508,.055,.086):vec3(.714,.281,.297),flank*(.46+.5*mid));
		c=mix(c,pearl,breast*.63);
		face=rose?vec3(.83,.26,.19):vec3(1.,.68,.634);
		angle=vec3(.57,.41,.82);
		mirror=zone*(rose?.253:.43);
	}else if(pattern==6||pattern==9){
		c=mix(c,vec3(.61,.637,.59),.68);
		if(pattern==9){
			c=mix(c,vec3(.48,.219,.177),.64*blot(p,vec2(.054,-.045),vec2(.119,.092)));
			c=mix(c,vec3(.253,.36,.395),.58*rear);
		}
		face=vec3(.984,.867,.61);
		angle=vec3(.59,.762,.925);
		mirror=zone*(pattern==9?.166:.65);
	}else if(pattern==7||pattern==15){
		bool galaxy=pattern==15;
		vec2 q=p*(galaxy?vec2(12.,32.):vec2(21.,25.))+offset;
		float coils=filigree(q+.34*sin(q.yx*1.94));
		float neck=galaxy?smoothstep(-.168,.034,x):1.-flank;
		c=mix(vec3(.013,.021,.014),galaxy?vec3(.444,.53,.197):vec3(.724,.44,.069),coils);
		c=mix(c,galaxy?vec3(.343,.335,.083):silver,neck);
		if(galaxy)c=mix(c,dark,neck*zone*smoothstep(.69,.85,mottled));
		face=galaxy?vec3(.391,.886,.383):vec3(.98,.619,.08);
		angle=vec3(.047,.455,.398);
		mirror=zone*(.22*coils+.41*neck);
	}else if(pattern==8){
		c=mix(c,vec3(.014,.101,.164),flank*.87);
		c=mix(c,dark,smoothstep(.52,.78,noise)*flank);
		c=mix(c,vec3(.827,.12,.027),smoothstep(.58,.81,mottled)*flank*(1.-mid));
		mirror=zone*(.17+.42*mid*noise);
	}else if(pattern==10){
		c=mix(vec3(.51,.012,.006),vec3(.929,.077,.015),.58*breast+.34*noise);
		face=vec3(1.,.294,.059);
		angle=vec3(.965,.169,.124);
		mirror=.112*zone;
	}else if(pattern==12){
		float bands=cos(59.*x+24.*y+noise*3.+mottled*.85);
		c=mix(c,mix(vec3(.811,.42,.033),dark,smoothstep(.13,.63,bands)*(.52+.45*mid)),flank);
		face=vec3(.973,.59,.091);
		angle=vec3(.55,.69,.072);
		mirror=zone*.27;
	}
	float snout=smoothstep(.175,.372,x);
	float gill=blot(p,vec2(.244,-.005),vec2(.086,.095));
	vec3 forehead=mix(vec3(.58,.414,.309),vec3(.167,.158,.117),smoothstep(.016,.107,y));
	c=mix(c,forehead,snout*(pattern==10?.18:.86));
	c=mix(c,vec3(.63,.168,.119),gill*(.23+.41*noise));
	c*=1.-.52*spine;
	c=mix(c,root_color*(.45+.58*mid),inherited.x*.72*flank);
	c=mix(silver,c,intensity);
	c*=.54+.46*smoothstep(.038,.061,length(p-vec2(.34,.052)));
	c*=.88+.229*mottled+.64*grit;
	c=mix(c,vec3(.692,.414,.127),.49*blot(p,vec2(.19,-.023),vec2(.056,.077))*noise);
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	float resolved=1.-smoothstep(.2,1.,length(fwidth(UV)));
	vec2 cell=UV;
	float row=fract(cell.y)-.5;
	cell.x+=.5*mod(floor(cell.y),2.)+.2-1.32*row*row;
	float seed=grain_id(floor(cell)+offset);
	float fold=fract(cell.x);
	float feather=1.-smoothstep(.25,.5,abs(row));
	seam=exp(-min(fold,1.-fold)*16.)*feather;
	float lip=exp(-abs(fold-.178)*8.)*feather;
	c*=1.+zone*resolved*(.39*(seed-.5)-.55*seam+.205*lip);
	// Short overlapping fin rays visible through the thinning caudal socket.
	float socket=1.-smoothstep(-.539,-.386,x+.024*(mottled-.5)+.55*abs(y-.024));
	float axis=atan(y-.022,max(.034,-x-.363));
	float strands=.5+.5*cos(axis*57.+1.23*noise+.74*mottled);
	vec3 joint=mix(root_color,accent,.14+.4*strands);
	if(pattern==3||pattern==5)joint=mix(vec3(.009,.024,.103),vec3(.031,.164,.419),strands);
	if(pattern==1||pattern==14)joint=dark;
	c=mix(c,joint,socket*(.29+.58*strands)*intensity);
	if(adult_dam){
		vec2 mark=(p-vec2(-.109,-.096))/mix(vec2(.056,.041),vec2(.083,.062),gravid);
		c=mix(c,vec3(.028,.014,.012),(.55+.41*gravid)*(1.-smoothstep(.46,1.26,length(mark)+.21*mottled)));
	}
	ALBEDO=pattern<0?COLOR.rgb:c;
	ROUGHNESS=.563-.062*mottled-.124*lip*zone;
	SPECULAR=.196;
	vec3 src=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	vec3 lamp=normalize(src+vec3(.00001));
	float gain=key_light.w*radiance/(1.+(distant_key?0.:.021*dot(src,src)));
	vec3 h=normalize(lamp+VIEW+vec3(.00001));
	float alignment=clamp(dot(h,NORMAL),0.,1.);
	// Local scale axes vary around the curved lip. Iridescent tiles
	// enter and leave reflection at slightly different body angles.
	vec3 axis_u=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz);
	vec3 axis_v=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	float patch=grain_id(floor(cell)+offset+21.37);
	vec3 platelet=normalize(NORMAL+resolved*(axis_u*(.49*(seed-.5)-.17*lip+.11*grit)+axis_v*(.47*(patch-.5)-.16*row+.13*grit)));
	alignment=clamp(dot(h,platelet),0.,1.);
	float glint=pow(alignment,74.)*(.49+4.28*lip+3.6*seed*seed);
	float flake=glint*(.75+.74*grit)+.62*pow(alignment,15.)*(.37+.89*seed);
	float shift=smoothstep(.02,.53,1.-dot(VIEW,NORMAL)+.28*(1.-alignment)+.24*(seed-.5));
	vec3 hue=mix(mix(face,angle,shift),root_color,inherited.x*.58);
	float fires=mix(.56,.17+seed*.98+.63*lip, resolved);
	vec3 iridescence=hue*(.21+.79*pow(alignment,6.))*fires+mix(hue,vec3(.89,.967,1.),.46)*flake;
	float cheek=1.69*(.74*gill+.19*snout)*smoothstep(.24,.76,mottled)*(pattern==10?.22:1.);
	vec3 shine=iridescence*mirror*intensity+vec3(.59,.837,.795)*cheek;
	shine+=hue*socket*strands*.094*intensity;
	EMISSION=key_rgb*gain*shine*smoothstep(-.35,.59,dot(lamp,NORMAL));
	EMISSION/=1.+.22*EMISSION;
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,lamp,key_rgb*gain,true,vec2(0.),vec2(25.,32.),16.);
}
