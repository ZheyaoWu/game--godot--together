shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform int kind;
uniform int part;
uniform float depth;
uniform float pale;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
varying vec2 p;
void vertex(){
	p=VERTEX.xy;
	float u=part==1?1.+UV.x:clamp((.18-VERTEX.x)/.77,0.,1.);
	float force=(.12+.81*fold)*min(1.,power*2.);
	if(part==1){
		VERTEX.y*=1.-.23*fold*UV.x;
		VERTEX.x+=.034*fold*UV.x;
	}
	if(part!=4){
		VERTEX.z+=u*u*(.068*force*sin(phase*1.74-u*1.78)-.048*steering);
		if(part>1) VERTEX.y-=sign(VERTEX.y)*UV.x*.027*fold;
	}
}
#include "pearl.gdshaderinc"
void fragment(){
	float x=p.x;
	float y=p.y/depth;
	vec3 silver=vec3(.59,.67,.68);
	vec3 black=vec3(.012,.017,.027);
	vec3 red=vec3(.77,.007,.014);
	vec3 col=silver;
	float alpha=1.;
	float spark=0.;
	if(part==0){
		float band=y-.23+.44*x*x+.023*sin(12.*x);
		float scale_glow=pow(max(0.,1.-abs(y-.46)),4.);
		float side=1.-smoothstep(.28,.37,x);
		float footprint=min(.31,fwidth(band)*.32);
		float stripe=(1.-smoothstep(.096-footprint*.25,.195+footprint,abs(band)))*side;
		col*=1.-.72*smoothstep(.05,.93,y);
		if(kind<=2){
			float start=kind==1?.34:(kind==0?-.024:-.19);
			float patch=(1.-smoothstep(start-.095,start+.052,x-.036*y))*(1.-smoothstep(-.13,.05,band));
			col=mix(col,red,patch*(kind==2?.43:1.));
			col=mix(col,kind==2?vec3(.01,.94,.58):vec3(.016,.49,1.),stripe);
			float shift=smoothstep(.35,.95,abs(dot(NORMAL,VIEW)));
			col=mix(col,vec3(.014,.79,.89),stripe*(1.-shift)*.48);
			float fade=smoothstep(-.62,-.39,x)*(1.-smoothstep(.24,.36,x));
			float prism=.5+.5*sin(9.*x+4.*dot(NORMAL,VIEW));
			col=mix(col,silver,(1.-fade)*stripe*.41);
			col+=vec3(.025,.15,.18)*stripe*prism;
			spark=stripe*(.44+.55*prism)*fade;
		}else if(kind==3){
			col=mix(col,red,smoothstep(.19,.38,x+.033*sin(y*6.)+.055*y));
			col=mix(col,black,(1.-smoothstep(-.53,-.24,x))*(1.-smoothstep(.03,.136,abs(y))));
		}else if(kind==4){
			col=mix(col,black,side*(1.-smoothstep(.27,.42,abs(band+.31))));
			col=mix(col,vec3(.92,1.,.67),stripe);
			spark=stripe*.53;
		}else if(kind==5){
			col=mix(vec3(1.,.31,.044),vec3(.64,.047,.004),.46+.36*y);
			col+=vec3(.24,.077,.01)*stripe;
		}else if(kind==6){
			float bars=min(abs(x-.06*y-.18),abs(x-.069*y+.075));
			col=mix(col,black,.83*(1.-smoothstep(.026,.065,bars)));
			col*=.44+.56*smoothstep(-.35,.11,x);
		}else if(kind==7){
			col*=vec3(1.41,1.22,.43);
		}else if(kind==8){
			col=mix(col,black,1.-smoothstep(.052,.092,abs(x+.473)));
		}else if(kind==9){
			col=mix(vec3(.17,.53,.72),vec3(.99,.45,.084),1.-smoothstep(.07,.31,abs(band)));
		}else if(kind==10){
			col*=vec3(.84,.81,1.13);
		}else if(kind==12){
			float dark=(1.-smoothstep(.1,.22,abs(band+.29)))*side;
			col=mix(col*vec3(1.08,.92,.69),black,dark);
			col=mix(col,vec3(.98,.72,.21),stripe);
			spark=.36*stripe;
		}else if(kind==13){
			col=mix(vec3(1.,.32,.095),vec3(.54,.029,.012),smoothstep(-.94,.62,y));
			float mark=length(vec2((x-.205+y*.053)*17.,(y-.18)*2.2));
			col=mix(col,black,1.-smoothstep(.72,1.13,mark));
		}else{
			alpha=.5+.37*smoothstep(.22,.83,abs(y));
			col=mix(col,vec3(.57,.17,.165),.53*(1.-smoothstep(.03,.16,length(vec2(x-.22,p.y+.05)))));
			col+=vec3(.15,.034,.01)*stripe;
		}
		vec2 grid=p*vec2(19.,23.);
		grid.x+=.5*mod(floor(grid.y),2.);
		float s=fract(sin(dot(floor(grid),vec2(12.3,71.4)))*3581.);
		float flake=pow(max(0.,1.-length(fract(grid)-.5)*1.8),2.);
		float flash=pow(max(0.,sin(s*19.+VIEW.x*7.+NORMAL.x*3.)),6.);
		float resolved=1.-smoothstep(.4,1.22,length(fwidth(p)*vec2(19.,23.)));
		col*=mix(.93,.8+.18*s+.19*flake,resolved);
		col+=vec3(.053,.085,.116)*scale_glow;
		spark+=mix(.021,flake*flash,resolved)*(kind==10?2.6:(kind==9?1.3:.43));
		col*=1.-.25*(1.-smoothstep(.004,.016,abs(x-.292+.052*cos(y*3.))));
	}else{
		float r=UV.x;
		float v=UV.y;
		float lines=pow(abs(cos(v*37.7)),9.);
		alpha=.21+.27*lines+.24*(1.-r);
		float rib=pow(abs(cos(v*62.83+sin(r*3.14)*.65)),8.);
		alpha+=.14*rib;
		col+=vec3(.08,.14,.14)*rib;
		if(part==1) alpha*=1.-.37*smoothstep(.85,1.,r);
		if(kind==3 && part==1){
			col=mix(vec3(.92),black,smoothstep(.21,.53,cos((v-.5)*(16.9+.93*r))));
			alpha=.9;
		}
		if(kind==3 && part==1) alpha=.97;
		if(kind<=2 && part==1 && kind!=2) col=mix(red,col,smoothstep(.0,.41,r));
		if(kind==5 || (kind==11 && part==1)){ col=red+vec3(0.,kind==5?.15:.01,0.); alpha+=.31; }
		if(kind==6 && part<=3){col=black+vec3(.09*lines);alpha+=.37;}
		if(kind==7 && part<=3){col=mix(vec3(1.,.77,.12),black,smoothstep(.8,.9,r));alpha+=.33;}
		if(kind==9){col=mix(vec3(.26,.44,.82),vec3(1.,.79,.54),lines);alpha+=.22;}
		if(kind==12 && part==1){col=vec3(.97,.105,.024);alpha+=.38;}
		if(kind==13){
			col=red+vec3(.12,.047,.015);
			if(part==2 || part==3){
				col=mix(col,black,smoothstep(part==2?.16:.62,.79,r));
				col=mix(col,vec3(.99,.92,.78),smoothstep(.88,.97,r));
			}
			alpha+=.39;
		}
		if(kind==10){col+=vec3(.16,.07,.33);}
	}
	if(part==0){
		float rim=abs(x-.292+.052*cos(y*3.));
		col+=vec3(.12,.20,.19)*(1.-smoothstep(.002,.012,abs(rim-.019)))*(1.-smoothstep(.46,.7,abs(y)));
		col=lacquer(col,p,NORMAL,VIEW,y,1.-smoothstep(.24,.31,x));
	}
	ALBEDO=mix(silver,col,pale)*.84;
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	float shine=part==0 ? (kind==10?1.65:.86)*(1.-smoothstep(.19,.37,x)):.07;
	float band_light=spark+.15*max(0.,col.r-col.g)+.11*shine;
	EMISSION=pearl_flash(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,col,band_light,shine)+.154*spark*col*radiance;
	SPECULAR=.24;
	ALPHA=min(1.,alpha);
	ROUGHNESS=.32;
}
