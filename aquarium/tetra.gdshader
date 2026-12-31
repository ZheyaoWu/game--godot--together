shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform int kind;
uniform float gape=0.;
uniform bool elite=false;
uniform bool net_ready=false;
uniform int stream_tint=0;
uniform bool display_male;
uniform int part;
uniform float depth;
uniform float pale;
uniform float night_rest=0.;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
varying vec2 p;
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
	separation=fish_relief(VERTEX,NORMAL,part==0,UV,.329+.047*UV.x*UV.x-.024*UV.x,phase,(part==1?18.:12.));
	p=VERTEX.xy;
	if(part==0 && gape>0.){
		float f=smoothstep(.45,.55,VERTEX.x)*gape;
		VERTEX.y+=f*(.04*UV.x-.009);
		VERTEX.z+=f*.03*UV.y;
		NORMAL=normalize(mix(NORMAL,vec3(.24,UV.x,UV.y),f*.82));
	}
	float u=part==1?1.-VERTEX.x/.77:clamp((.18-VERTEX.x)/.77,0.,1.);
	float force=(.12+.81*fold)*min(1.,power*2.);
	if(part==1){
		VERTEX.y*=1.-.23*fold*UV.x;
		VERTEX.z+=.018*UV.x*UV.x*sin(phase*1.7-UV.x*4.+UV.y*3.);
		VERTEX.x+=.034*fold*UV.x;
	}
	if(part!=4){
		float wave=phase*1.74-u*2.42;
		if(kind==15||kind==16){
			force*=smoothstep(.015,.26,fold);
			if(part==2) VERTEX.y+=UV.x*.015*sin(phase*.65-UV.y+float(kind));
		}
		if((kind==9||kind==10)&&display_male && (part==2||part==3)){
			VERTEX.z+=.046*UV.x*UV.x*sin(phase*.8-4.*UV.x+2.*UV.y);
		}
		float bend=.071*force*sin(wave)-.094*steering;
		VERTEX.z+=u*u*bend;
		// Rotate the scale normals with the travelling body wave.
		float dzdx=(2.42*u*u*.071*force*cos(wave)-2.*u*bend)/.77;
		NORMAL=normalize(vec3(NORMAL.x-NORMAL.z*dzdx,NORMAL.yz));
		if(part>1) VERTEX.y-=sign(VERTEX.y)*UV.x*.027*fold;
	}
}
#include "pearl.gdshaderinc"
float clay_grain(vec2 coord){
 vec2 g=coord*147.;
 vec3 h=fract(floor(g).xyx*vec3(.1031,.11369,.13787));
 h+=dot(h,h.yzx+19.19);
 return (fract((h.x+h.y)*h.z)-.5)*(1.-smoothstep(.3,1.,length(fwidth(g))));
}
void fragment(){
	float x=p.x;

	float y=p.y/depth;
	vec3 silver=vec3(.59,.67,.68);
	vec3 black=vec3(.012,.017,.027);
	vec3 red=vec3(.77,.007,.014);
	if(kind<=1) red=mix(red,vec3(.32,.20,.16),night_rest*(kind==1?.92:.73));
	vec3 col=silver;
	float alpha=1.;
	float spark=0.;
	vec3 direct=vec3(.64,.87,.94);
	vec3 glancing=vec3(.38,.57,.81);
	float shine=.24;
	if(part==0){
		float band=y-.23+.44*x*x+.023*sin(12.*x)+.014*sin(72.*x+3.*y);
		float scale_glow=pow(max(0.,1.-abs(y-.46)),4.);
		float side=1.-smoothstep(.28,.37,x);
		float footprint=min(.31,fwidth(band)*.32);
		float stripe=(1.-smoothstep(.096-footprint*.25,.195+footprint,abs(band)))*side;
		col*=1.-.72*smoothstep(.05,.93,y);
		if(kind<=2){
			float width=kind==2?.73:(kind==1?1.02:.88);
			stripe=(1.-smoothstep(.09*width-.2*footprint,.177*width+footprint,abs(band)))*side;
			float start=kind==1?.34:(kind==0?-.024:-.19);
			float patch=(1.-smoothstep(start-.095,start+.052,x-.036*y))*(1.-smoothstep(-.13,.05,band));
			col=mix(col,red,patch*(kind==2?.32:1.));
			float start_band=kind==2?-.625:(kind==1?-.429:-.46);
			float fade=smoothstep(start_band-.035,start_band+.066,x)*(1.-smoothstep(.29,.37,x));
			float core=1.-smoothstep(.018,.136+footprint,abs(band));
			direct=kind==2?vec3(.002,.91,.41):(kind==1?vec3(.006,.38,1.):vec3(.004,.73,.97));
			glancing=kind==2?vec3(.003,.49,1.):vec3(.04,.105,1.);
			if(kind<=1){
				vec3 dim=kind==0?vec3(.17,.065,.46):vec3(.24,.21,.19);
				direct=mix(direct,dim,night_rest);
				glancing=mix(glancing,dim*.64,night_rest);
			}
			float line=stripe*fade;
			float back=smoothstep(.07,.31,band);
			col=mix(col,vec3(.022,.073,.117),back*.77);
			col+=vec3(.013,.053,.078)*smoothstep(.35,.92,y);
			if(kind!=2) col=mix(col,vec3(.9,.004,.009),.21*patch*(1.-night_rest));
			col=mix(col,mix(glancing,direct,.5)*(.36+.18*core),line);
			// Narrow directional lobe on the iridescent stripe as the flank rolls.
			float sweep=1.-smoothstep(.0,.24,abs(abs(dot(NORMAL,VIEW))-.79));
			spark=line*(.42+.47*core+.81*core*sweep);
			shine=.18*(1.-patch)+.26*line;
		}else if(kind==3){
			spark=.095*side*(1.-smoothstep(.05,.46,abs(band)))*smoothstep(-.46,-.28,x);
			shine=.24*side;
			col=mix(col,red,smoothstep(.174,.33,x+.027*sin(y*6.)+.041*y+.011*sin(53.*y+42.*x)));
			col=mix(col,black,(1.-smoothstep(-.53,-.24,x))*(1.-smoothstep(.03,.136,abs(y))));
		}else if(kind==4){
			col=mix(col,black,side*(1.-smoothstep(.27,.42,abs(band+.31))));
			col=mix(col,vec3(.88,.77,.41),stripe*.87);
			direct=vec3(1.,.89,.36);
			glancing=vec3(.19,.93,.84);
			spark=stripe*.44;
			shine=.18*stripe;
		}else if(kind==5){
			col=mix(vec3(1.,.31,.044),vec3(.64,.047,.004),.46+.36*y);
			col+=vec3(.24,.077,.01)*stripe;
			direct=vec3(1.,.43,.06); glancing=vec3(1.,.69,.17);
			spark=.19*stripe;
			col*=.95+.18*smoothstep(-.4,.23,y);
			shine=.08;
		}else if(kind==6){
			float bars=min(abs(x-.06*y-.18),abs(x-.069*y+.075));
			col=mix(col,black,.83*(1.-smoothstep(.026,.065,bars)));
			col*=.44+.56*smoothstep(-.35,.11,x);
			shine=.44*smoothstep(.05,.09,bars)*smoothstep(-.28,.09,x);
			spark=.23*shine*side;
		}else if(kind==7){
			col*=vec3(1.4,1.21,.38);
			col=mix(col,vec3(.97,.84,.11),.53*stripe);
			direct=vec3(.94,.93,.17); glancing=vec3(.47,.91,.36);
			spark=.22*side*smoothstep(-.52,.35,y);
		}else if(kind==8){
			shine=.54*smoothstep(-.4,-.33,x);
			spark=shine*.24*side*smoothstep(-.5,.2,y);
			col=mix(col,vec3(.93,.92,.67),1.-smoothstep(.072,.106,abs(x+.412)));
			col=mix(col,black,1.-smoothstep(.048,.074,abs(x+.527)));
		}else if(kind==9){
			float copper=1.-smoothstep(.039,.28,abs(band+.13));
			direct=mix(vec3(.012,.65,.57),vec3(1.,.48,.038),copper);
			glancing=mix(vec3(.14,.105,.88),vec3(.96,.18,.04),copper);
			col=mix(silver,direct*.54,smoothstep(-.85,-.14,y)*(display_male?1.:.54));
			col*=1.-.58*smoothstep(.3,.86,y);
			spark=side*(.11+.48*smoothstep(-.82,.19,y))*(display_male?1.:.51);
			shine=.76;
		}else if(kind==10){
			col*=vec3(.84,.81,1.13);
			direct=vec3(.89,.94,1.); glancing=vec3(.57,.29,.95);
			shine=.83*side;
			spark=.18*side;
		}else if(kind==14){
			float bars=smoothstep(.19,.75,cos(79.*x+1.1*y+.57*sin(x*27.)))*side*(1.-smoothstep(.37,.81,abs(y)));
			vec3 blush=mix(vec3(.96,.32,.16),vec3(.87,.061,.034),.5+.42*sin(x*29.));
			col=mix(silver,blush,display_male?.97:.24);
			col=mix(col,vec3(.018,.36,.43),smoothstep(.0,.68,y)*.82);
			col=mix(col,vec3(.005,.097,.176),bars*(display_male?.99:.72));
			col=mix(col,silver,smoothstep(.41,.82,-y));
			float shoulder=smoothstep(.205,.34,x)*(1.-smoothstep(.35,.412,x))*smoothstep(-.46,.14,y);
			direct=vec3(.008,.72,.51);
			glancing=vec3(.013,.22,.94);
			spark=(bars*.63+.27*shoulder+.16*side*smoothstep(.2,.73,y))*(display_male?1.:.22);
			shine=.26;
			if(display_male) col=mix(col,vec3(.004,.26,.31),smoothstep(.22,.37,x)*smoothstep(-.5,.29,y));
		}else if(kind==17){
			col=mix(vec3(.99,.72,.28),vec3(.24,.084,.014),smoothstep(-.54,.89,y));
			vec2 tiles=p*vec2(22.,27.);
			tiles.x+=.5*mod(floor(tiles.y),2.);
			float arc=length(fract(tiles)-vec2(.63,.5));
			col*=1.-.37*side*smoothstep(.37,.52,arc)*(1.-smoothstep(.51,.74,arc));
			spark=.54*side; direct=vec3(1.,.71,.14); glancing=vec3(1.,.39,.07);
		}else if(kind==18){
			col=mix(vec3(.78,.9,.95),vec3(.036,.126,.19),smoothstep(-.12,.84,y));
			col+=vec3(.16,.22,.24)*stripe;
			spark=side*(.29+stripe*.6); glancing=vec3(.21,.62,1.);
		}else if(kind>=15 && kind<=16){
			float mottled=sin(x*45.+3.*sin(9.*y))+cos(y*24.+2.*sin(x*27.));
			col=mix(vec3(.77,.62,.36),vec3(.18,.115,.053),smoothstep(-.82,.87,y+.15*mottled));
			float blotch=smoothstep(.1,.65,cos(x*43.+.7*sin(5.*y)))*(1.-smoothstep(.12,.43,abs(y+.12+.08*mottled)));
			float cheek=kind==15?1.-smoothstep(.18,.48,abs(mottled)):1.-smoothstep(.02,.052,abs(x-.351+.044*y));
			col=mix(col,black,.84*mix(blotch,cheek,smoothstep(.18,.25,x)));
			col=mix(col,vec3(.86,.71,.42),smoothstep(.55,.89,-y)*.67);
			direct=vec3(.15,.56,.62);
			glancing=vec3(.13,.29,.75);
			shine=.13*(1.-blotch);
			spark=kind==15?.17*side*(1.-blotch)*smoothstep(1.48,1.97,mottled):0.;
		}else if(kind==12){
			float spine=y-.27+.52*x*x;
			float gold=(1.-smoothstep(.028,.102+footprint*.23,abs(spine)))*side;
			float belly=smoothstep(-.94,-.61,y-.26*x)*side*(1.-smoothstep(-.16,-.045,spine));
			float tile=cos(105.*x+1.35*cos(17.*y))+cos(24.*y);
			col=mix(vec3(.64,.65,.46),vec3(.14,.14,.045),smoothstep(.28,.88,y));
			col*=1.+.19*tile*smoothstep(.27,.6,y);
			col=mix(col,vec3(.005,.009,.021)+vec3(.009,.024,.05)*max(0.,tile),belly);
			col=mix(col,vec3(.96,.54,.064)+.07*tile,gold);
			direct=vec3(1.,.64,.062);
			glancing=vec3(.57,.96,.17);
			spark=.99*gold;
			shine=.26*(1.-belly)+.38*gold;
		}else if(kind==13){
			col=mix(vec3(1.,.32,.095),vec3(.54,.029,.012),smoothstep(-.94,.62,y));
			float mark=length(vec2((x-.205+y*.053)*17.,(y-.18)*2.2));
			col=mix(col,black,1.-smoothstep(.61,1.06,mark+.1*sin(16.*y)));
			shine=.14*smoothstep(1.,1.5,mark);
		}else{
			spark=.12*stripe;
			alpha=.42+.47*smoothstep(.22,.83,abs(y));
			col=mix(col,vec3(.57,.17,.165),.53*(1.-smoothstep(.03,.16,length(vec2(x-.22,p.y+.05)))));
			col+=vec3(.15,.034,.01)*stripe;
		}
		vec2 grid=p*vec2(28.,37.)+.075*sin(p.yx*45.);
		grid.x+=.5*mod(floor(grid.y),2.);
		float s=fract(sin(dot(floor(grid),vec2(12.3,71.4)))*3581.);
		float flake=pow(max(0.,1.-length(fract(grid)-.5)*1.8),2.);
		float resolved=1.-smoothstep(.4,1.22,length(fwidth(p)*vec2(19.,23.)));
		col*=mix(.89,.74+.25*s+.21*flake,resolved);
		if(kind<14){
			// Match UV2 to the mesh ridges. The rear lip curves across each row.
			vec2 tile=UV2;
			float detail=1.-smoothstep(.31,1.,length(fwidth(tile)));
			tile.x+=.5*mod(floor(tile.y),2.);
			vec2 f=fract(tile)-.5;
			float arc=f.x+.46-f.y*f.y*1.32;
			float border=1.-smoothstep(.008,.081,abs(arc));
			float lip=1.-smoothstep(.012,.123,abs(arc-.108));
			float body=detail*smoothstep(-.57,-.34,x)*(1.-smoothstep(.15,.27,x));
			float seed=fract(sin(dot(floor(tile),vec2(19.37,53.61)))*3714.63);
			float angle=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
			float flash=1.-smoothstep(.0,.098,abs(angle-.79-(seed-.5)*.31));
			float reflection=body*lip*(.19+.81*flash);
			col*=1.+body*(.12*(seed-.5)-.22*border+.11*lip);
			shine+=reflection*(kind==10?1.7:.54);
			spark+=reflection*(kind==9 || kind==10?.36:.095);
			float orbit=length(p-vec2(.396,.023));
			col*=.5+.5*smoothstep(.039,.084,orbit);
			float shoulder=smoothstep(.26,.31,x);
			float belly=1.-smoothstep(-.88,-.28,y);
			col*=1.-.23*belly;
			col+=vec3(.034,.068,.09)*smoothstep(.07,.39,y)*shoulder;
			col=mix(vec3(dot(col,vec3(.21,.72,.07))),col,1.18);
			col=max(col,vec3(.002));
		}
		col+=vec3(.053,.085,.116)*scale_glow;
		if(kind==10){
			float gem=smoothstep(.48,.94,s)*flake;
			spark+=side*mix(.09,gem*1.86,resolved);
			direct=mix(direct,vec3(.31,1.,.84),resolved*s);
		}
		col*=1.-.25*(1.-smoothstep(.004,.016,abs(x-.292+.052*cos(y*3.))));
	}else{
		shine=0.;
		float r=UV.x;
		float v=UV.y;
		float bone=v*(part==1?18.:part==3?15.:10.)+.093*sin(7.*r+11.*v);
		float lines=1.-smoothstep(.0,.114,abs(abs(fract(bone+.5)-.5)-.26*smoothstep(.39,.94,r)));
		alpha=.14+.19*lines+.25*(1.-r);
		float rib=pow(abs(cos(v*62.83+sin(r*3.14)*.65)),8.);
		alpha+=.08*rib;
		col*=.78+.17*sin(6.283*bone)+.06*cos(25.1*bone);
		col+=vec3(.08,.14,.14)*rib;
		if(part==1) alpha*=1.-.37*smoothstep(.85,1.,r);
		if(kind<14){
			float edge=smoothstep(.82,.99,r);
			float fin_ray=lines*smoothstep(.05,.55,r)+.36*rib;
			alpha*=.82;
			alpha+=.16*fin_ray;
			col+=vec3(.18,.24,.21)*fin_ray;
			if(part==3 && kind==0){
				float white=(1.-smoothstep(.05,.18,v))*smoothstep(.29,.71,r);
				col=mix(col,vec3(.92,.98,1.),white);
				alpha+=.52*white;
			}
			if(kind==3 && part==1){
				float bars=smoothstep(.12,.39,cos((v-.5)*(17.9+.35*r)));
				col=mix(vec3(.87,.94,.96),black,bars);
				alpha=.83+bars*.15;
			}
			if(kind==9 || kind==10){
				float trim=edge*(display_male?.84:.29);
				col=mix(col,vec3(.8,.93,1.),trim);
				alpha+=.39*trim;
			}
		}
		if(kind<=2 && part==1 && kind!=2) col=mix(red,col,smoothstep(.0,.41,r));
		if(kind==5 || (kind==11 && part==1)){ col=red+vec3(0.,kind==5?.15:.01,0.); alpha+=.31; }
		if(kind==6 && (part==2 || part==3)){col=black+vec3(.09*lines);alpha+=.37;}
		if(kind==7 && (part==2 || part==3)){col=mix(vec3(1.,.77,.12),black,smoothstep(.8,.9,r));alpha+=.33;}
		if(kind==9){col=mix(vec3(.24,.28,.67),vec3(.98,.79,.6),max(lines*.69,smoothstep(.8,.99,r)));alpha+=.22;}
		if(kind==14){
			col=mix(vec3(.18,.45,.5),vec3(.96,.18,.085),part==3 || part==6?.92:.26);
			col=mix(col,vec3(.95,.83,.53),smoothstep(.82,.98,r));
			alpha+=display_male?.37:.17;
		}
		if(kind==15 || kind==16){
			float dots=smoothstep(.42,.85,sin(r*28.)*cos(v*44.));
			col=mix(vec3(.63,.41,.14),black,dots);
			if(kind==16 && part==2) col=mix(vec3(.17,.104,.068),vec3(.96,.59,.21),smoothstep(.71,.97,r));
			alpha+=.32;
		}
		if(kind==17 || kind==18){
			col=kind==17?mix(vec3(.79,.32,.036),vec3(.91,.063,.018),r):mix(vec3(.23,.46,.59),vec3(.035,.095,.17),r);
			col+=.14*lines; alpha+=.34;
		}
		if(kind==12 && part==1){col=mix(vec3(.032,.018,.017),vec3(.96,.093,.009),smoothstep(.0,.25,r));
			col+=vec3(.18,.14,.035)*rib;
			alpha+=.46*smoothstep(.0,.21,abs(v-.5));}
		if(kind==13){
			col=red+vec3(.12,.047,.015);
			if(part==2 || part==3){
				col=mix(col,black,smoothstep(part==2?.16:.62,.79,r));
				col=mix(col,vec3(.99,.92,.78),smoothstep(.88,.97,r));
			}
			alpha+=.39;
		}
		if(kind==7 && (part==2 || part==3)){
			float lead=1.-smoothstep(.22,.51,v);
			float trim=smoothstep(display_male?.78:.91,.997,r);
			col=mix(col,black,max(lead*float(part==2),trim));
			col=mix(col,vec3(.96,.99,.85),lead*smoothstep(.87,.98,r));
			alpha+=.24*lead;
		}
		if(kind==11 && (part==3||part==6)){
			float frost=(1.-smoothstep(.16,.39,v))*smoothstep(.45,.94,r);
			col=mix(col,vec3(.89,1.,1.),frost);
			alpha+=.51*frost;
		}
		if(kind==6 && part==3) col+=vec3(.045,.058,.083)*r*r;
		if(part==4){
			alpha=min(.63,.14+.2*lines+.18*(1.-r)+.09*rib);
			col=mix(col,silver,.43);
		}
		if(kind==10 || kind==9){
			direct=vec3(.54,.59,.99); glancing=vec3(.31,.77,.87);
			spark=(.28*lines+.24*smoothstep(.84,.99,r))*smoothstep(.23,.86,r);
			if(kind==10) col+=vec3(.16,.07,.33);
		}
	}
	if(part==0){
		float rim=x-.292+.052*cos(y*3.);
		if(kind>=14) rim=abs(rim);
		col+=vec3(.12,.20,.19)*(kind<14?.48:1.)*(1.-smoothstep(.002,.012,abs(rim-.019)))*(1.-smoothstep(.46,.7,abs(y)));
		vec3 polished=lacquer(col,kind==12?p*1.62:p,NORMAL,VIEW,y,1.-smoothstep(.24,.31,x));
		col=mix(col,polished,kind<14?.56:1.);
	}
	if(kind<=1){
		spark*=1.-.82*night_rest;
		shine*=1.-.77*night_rest;
		if(kind==1) col=mix(col,vec3(.32,.26,.21),.34*night_rest);
	}
	if(elite){
		float seed=float(kind)*2.37;
		vec3 gold=kind==18 || kind==0 || kind==16?vec3(.34,.96,1.):vec3(1.,.67,.12);
		vec3 jewel=kind==17 || kind==13?vec3(.8,.048,.025):vec3(.086,.15,.56);
		if(part==0){
			float curl=y+.2*sin(11.*x+seed)+.14*sin(23.*x-seed);
			float trim=(1.-smoothstep(.035,.088,abs(abs(curl)-.27)))*(1.-smoothstep(.21,.36,x));
			if(kind==17){
				float seal=length(vec2((x+.08)*4.,y+.08));
				trim=max(trim,.87*(1.-smoothstep(.03,.087,abs(seal-.53))));
			}else if(kind==18){
				float slash=abs(sin((x+.09*y)*26.));
				trim=max(trim,(1.-smoothstep(.04,.26,slash))*smoothstep(.11,.59,y)*(1.-smoothstep(.28,.37,x)));
			}else if(kind==15 || kind==16){
				trim=max(trim,smoothstep(.79,.96,cos(x*38.+seed)*cos(6.*y))*(1.-smoothstep(.28,.37,x)));
			}else if(kind==14){
				trim=max(trim,smoothstep(.68,.91,cos(x*25.-abs(y)*4.))*(1.-smoothstep(.28,.37,x))*.8);
			}
			float stars=pow(max(0.,cos(42.*x+seed)*cos(12.*curl)),5.)*(1.-smoothstep(.25,.35,x));
			col=mix(col,jewel,.43*(1.-smoothstep(.22,.28,abs(curl))));
			col=mix(col,gold,trim*.88);
			spark+=.86*trim+stars; col+=gold*stars;
		}else{
			float lace=smoothstep(.83,.93,UV.x+.04*sin(39.*UV.y));
			col=mix(col,jewel,.42); col=mix(col,gold,lace);
			alpha+=.17+.32*lace; spark+=lace*.74;
		}
		direct=gold; glancing=mix(vec3(.9,.22,.61),gold,.25);
	}
	if(part==1 && kind<14){
		float base=1.-smoothstep(.039,.254,UV.x);
		alpha=mix(alpha,1.,base);
		vec3 root=kind<=1?red:kind==3?black:kind==5?vec3(.93,.13,.01):col*.79;
		col=mix(col,root,base*.73);
	}
	if(kind<14 && (part==1 || part==0)){
		float trunk=part==1?x-.59:x;
		float merge=1.-smoothstep(.012,.081,abs(trunk+.613));
		if(kind==2 && part==0) merge*=.22;
		vec3 joint=kind==3?black:kind==5||kind==13||kind==11?red:kind==6?black:kind==7?vec3(.67,.53,.08):silver*.53;
		if(kind<=1)joint=mix(red,silver*.41,smoothstep(-.06,.16,y));
		if(kind==12)joint=vec3(.25,.06,.014);
		if(kind==9)joint=mix(vec3(.22,.32,.54),vec3(.98,.52,.09),1.-smoothstep(.02,.19,abs(y)));
		col=mix(col,joint,merge*.9);
		spark*=1.-.8*merge;
		NORMAL=normalize(mix(faceforward(NORMAL,-VIEW,NORMAL),VIEW,merge*.86));
	}
	ALBEDO=mix(silver,col,pale)*.83;
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	EMISSION=pearl_flash(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,direct,glancing,spark*pale,shine);
	if(part==0 && kind<14){
		float body=smoothstep(-.58,-.38,x)*(1.-smoothstep(.21,.36,x));
		float veil=.41*spark;
		float points=.63*shine;
		float size=1.;
		if(kind<=2){
			// Confine the colour change to the longitudinal reflector.
			veil=.53*spark; points+=.31*spark;
			if(kind<=1){ veil*=1.-.92*night_rest; points*=1.-.92*night_rest; }
		}else if(kind==3||kind==8||kind==11){
			direct=kind==8?vec3(.89,.85,.63):vec3(.62,.86,.91);
			glancing=kind==11?vec3(.31,.76,.73):vec3(.42,.48,.79);
			veil+=kind==11?.048:.105;
			points+=kind==11?.07:.19;
		}else if(kind==4||kind==12){
			points+=.46*spark;
		}else if(kind==5||kind==13){
			direct=vec3(.94,.31,.095); glancing=vec3(.98,.54,.25);
			veil+=.044; points*=.71;
		}else if(kind==6){
			veil+=.16*shine;
		}else if(kind==7){
			veil+=.07*smoothstep(-.5,.24,y);
		}else if(kind==9){
			veil*=1.56; points*=display_male?1.22:.59;
		}else if(kind==10){
			size=.73; points*=1.49; veil*=.76;
		}
		EMISSION*=.74;
		EMISSION+=body*pale*scale_satin(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,direct,glancing,veil,points,size);
	}
	EMISSION+=ALBEDO*.065*radiance;
	if(part==0){
		float gill=abs(x-.329-.047*y*y+.024*y);
		float cover=(1.-smoothstep(.002,.011+fwidth(x),gill))*(1.-smoothstep(.48,.78,abs(y+.06)));
		ALBEDO*=1.-.28*cover;
		EMISSION+=cover*vec3(.064,.097,.091)*radiance*(.6+.4*sin(phase*2.));
	}else if(part==1 || part==2){
		float fine=1.-smoothstep(.013,.076,fwidth(UV.y));
		float rib=pow(.5+.5*cos(UV.y*68.+.67*sin(UV.x*7.)),7.)*fine;
		alpha*=.89+.23* rib;
		ALBEDO+=vec3(.14,.114,.071)*rib;
	}
	SPECULAR=part==0?.27:.14;
	ALPHA=min(1.,alpha);
	float tooth=clay_grain(p.xy); ALBEDO*=1.+.105*tooth; ROUGHNESS=(kind<14 && part==0)?.48:.64;
	if(stream_tint>0 && CAMERA_POSITION_WORLD.y>0.){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float path=clamp(-world.y/max(.24,normalize(CAMERA_POSITION_WORLD-world).y),0.,4.);
		float absorb=1.-exp(-.49*path);
		vec3 water=stream_tint==2 ? vec3(.038,.27,.23) : vec3(.15,.082,.027);
		ALBEDO=mix(ALBEDO,water,absorb*.72);
		EMISSION=EMISSION*(1.-absorb*.87)+water*absorb*.33;
	}
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,part==0,UV,vec2(26.,36.),(part==1?18.:12.));
	if(part!=0) ALPHA*=1.-.19*smoothstep(.12,1.,UV.x);
if(net_ready){
		float edge=1.-abs(dot(NORMAL,VIEW));
		EMISSION=EMISSION*.32+vec3(1.,.74,.015)*(.48+.67*edge);
		ALBEDO=mix(ALBEDO,vec3(1.,.77,.02),.46);
		ALPHA=max(ALPHA,.75);
	}
}
