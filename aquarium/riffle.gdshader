shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
#include "pearl.gdshaderinc"
uniform int species;
uniform int part;
uniform bool male;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
// Stroke phase, traveling wave amplitude, leading and trailing curvature.
uniform vec4 flex;
uniform float grip;
uniform float night_rest;
uniform bool net_ready;
uniform int stream_tint;
varying vec3 skin;
#include "res://dermis.gdshaderinc"
void vertex(){
	dermis=VERTEX;
	separation=fish_relief(VERTEX,NORMAL,part==0,UV,.213+4.*VERTEX.y*VERTEX.y,phase,15.);
	skin=VERTEX;
	float x=part==1 ? VERTEX.x-.59 : VERTEX.x;
	if(species>=4){
		// Integrate four short tangents, keeping the centreline length when
		// the tail curls. All fins sample the same spine as the body.
		bool paired=part==4 || part==6;
		if(paired) x+=part==6 ? -.064 : (species==6 || species==7 ? .30 : .187);
		float len=max(0.,.245-x);
		float strand=len*.845;
		float dx=0.;
		float dz=0.;
		float bend=0.;
		for(int i=0; i<4; i++){
			float t=strand*(float(i)+.5)*.25;
			float bias=mix(flex.z,flex.w,smoothstep(.1,.92,t));
			bend=t*(1.54*bias+flex.y*(.26+.94*t)*sin(flex.x-5.64*t));
			dx+=1.-cos(bend);
			dz-=sin(bend);
		}
		float weight=paired ? .47 : 1.;
		VERTEX.xz+=vec2(dx,dz)*len*.25*weight;
		if(!paired){
			VERTEX.x-=sin(bend)*VERTEX.z;
			VERTEX.z-=skin.z*(1.-cos(bend));
			NORMAL.xz=mat2(vec2(cos(bend),sin(bend)),vec2(-sin(bend),cos(bend)))*NORMAL.xz;
		}
		if(part==1){
			VERTEX.z+=.029*flex.y*UV.x*UV.x*sin(flex.x-5.8+1.8*UV.y);
			VERTEX.y*=1.+UV.x*(.09*grip-.14*fold);
		}
		if(paired){
			VERTEX.y+=.013*UV.x*sin(flex.x-2.8*UV.y)*(.93-.54*grip);
		}
		if(part==2 || part==5){
			float close=.68*fold+.17*grip*(1.+sin(flex.x*.5));
			VERTEX.xy-=vec2(.062,.052)*close*UV.x;
			VERTEX.z+=.015*UV.x*sin(flex.x-3.75*strand);
		}
	}else if(part!=4 && part!=6){
		float t=clamp((.21-x)/1.16,0.,1.);
		VERTEX.z+=t*t*(.126*power*fold*sin(phase*1.6-3.7*t)-.21*steering);
		if(part==2 || part==5){
			VERTEX.x-=.044*fold*UV.x;
			VERTEX.y-=.037*UV.x*fold;
		}
	}
}
float blob(vec2 xy,float r){
	float d=length(xy);
	float w=min(.13,.017+fwidth(d)*.46);
	return 1.-smoothstep(r-w,r+w,d);
}
float dots(vec2 uv,float r){
	return blob(fract(uv)-.5,r);
}
float ink(float x,float w){
	float aa=.001+min(.08,fwidth(x)*.54);
	return 1.-smoothstep(w-aa,w+aa,abs(x));
}
void fragment(){
	vec3 dark=vec3(.03,.019,.016);
	vec3 sand=vec3(.74,.52,.22);
	vec3 white=vec3(.94,.88,.69);
	vec3 red=vec3(.88,.071,.022);
	vec3 blue=vec3(.024,.68,.89);
	vec3 c=sand;
	float a=1.;
	float sheen=.09;
	float x=skin.x;
	float u=UV.x;
	float v=UV.y;
	float y=cos(v*6.283185);
	float side=abs(v-.5)*2.-.5;
	if(part==0){
		vec2 q=vec2(x,side*.44);
		float wiggle=sin(x*54.+y*6.)*.009+sin(x*102.-y*3.)*.004;
		float cheek=smoothstep(.245,.3,x);
		float belly=1.-smoothstep(-.92,-.18,y);
		vec2 scales=vec2(32.*u,20.*v);
		scales.x+=.5*mod(floor(scales.y),2.);
		float rim=ink(length((fract(scales)-.5)*vec2(1.,.8))-.392,.036);
		if(species<=3){
			float bars=species==3?7.:species==0?8.:6.;
			float cells=(x+.601)*bars/.874+.076*sin(19.*x)+.034*sin(48.*x+2.7*y);
			float erosion=.037*sin(x*171.+4.*y)*cos(12.*y)+wiggle*2.1;
			vec2 spot=vec2(fract(cells)-.5,(1.16+.27*sin(23.*x))*y+.123*sin(floor(cells)*5.15));
			float saddle=ink(fract(x*6.7+wiggle*2.)-.5,.21)*smoothstep(.32,.86,y);
			c=mix(species==1?vec3(.36,.23,.116):sand,dark,.51*saddle+.36*smoothstep(.18,1.,y));
			c=mix(c,white,belly*.79);
			c=mix(c,dark,.63*dots(vec2(19.*x+sin(y*7.)*.25,side*8.+sin(x*31.)*.24),.135));
			float cheekline=ink(fract(15.*(x+wiggle)-.65*y)-.5,.118);
			if(species==3 && male){
				c=mix(vec3(.57,.36,.12),white,belly*.88);
				c=mix(c,red,blob(spot*vec2(.92,.62),.356+erosion)*(1.-cheek));
				sheen=.39;
			}else{
				c=mix(c,species==2 && male?vec3(.51,.103,.026):dark,blob(spot,.328+erosion+.034*sin(72.*x))*(1.-cheek));
				if(species==0){
					c=mix(c,dark,.95*cheekline*cheek);
					c=mix(c,dark,blob(vec2((x-.237)*13.,y-.38),.297));
					c=mix(c,white,blob(vec2((x-.201)*23.,y-.429),.152));
				}else if(species==1){
					c=mix(c,vec3(.73,.35,.106),cheek*.38);
					c=mix(c,white,dots(q*vec2(32.,24.)+wiggle*9.,.189)*cheek);
					c=mix(c,dark,.49*cheek*ink(y-.18+sin(x*44.)*.102,.047));
					c=mix(c,dark,ink(x+.539,.014)*(.5+.5*cos(9.*y)));
				}else if(species==2){
					c=mix(c,white,.82*cheek);
					c=mix(c,male?red:dark,cheek*cheekline);
				}
			}
		}else if(species<=5){
			float zig=.056*sin(63.*x);
			if(!male){
				c=mix(sand,white,belly+.12);
				c=mix(c,dark,max(ink(y-.19+zig,.127),ink(y+.33+zig,.092)));
				c=mix(c,dark,blob(vec2(10.*(x+.54),y),.37));
			}else{
				c=vec3(.009,.037,.06);
				float stripe=ink(y-.19+.05*sin(11.*x),species==4?.66:.219);
				c=mix(c,species==4?vec3(.02,.33,.54):vec3(.02,.77,.64),stripe);
				if(species==5) c=mix(c,white,blob(vec2((x-.17)*9.,y+.29),.32));
				sheen=.2+stripe*.87;
			}
		}else if(species==6){
			float stripes=ink(fract(y*3.9+wiggle*4.)-.5,.156);
			float maze=dots(q*vec2(21.,17.)+vec2(wiggle*18.,.28*sin(21.*x)),.368);
			c=mix(dark,sand,mix(stripes,maze,max(cheek,smoothstep(.25,.83,y))));
			c=mix(c,white,.71*belly);
		}else if(species==7){
			c=mix(vec3(.014,.011,.028),white,dots(scales*vec2(.78,.6)+wiggle*7.,.183));
			c=mix(c,white,.52*belly);
		}else{
			c=mix(vec3(.32,.24,.128),white,.87*belly);
			c=mix(c,dark,.67*dots(q*16.+wiggle*17.,.37)*smoothstep(.05,.82,y));
			c=mix(c,dark,max(ink(y-.06+wiggle,.244)*smoothstep(-.46,-.37,x),ink(abs(x+.54)*8.+abs(y)*.65,.478)));
		}
		c*=1.-(.19+.08*step(7.5,float(species)))*rim*(1.-cheek);
		c+=vec3(.042,.042,.033)*dots(scales,.162);
		c*=1.-.32*ink(x-.268+.032*cos(y*3.),.004)*(1.-abs(y));
	}else{
		float rays=part==2?6.:part==1?16.:part==4?18.:10.;
		if(species>=6 && part==2) rays=9.;
		float ray=ink(fract(v*rays+.5)-.5,.066);
		a=.55+.37*ray;
		c=mix(vec3(.33,.192,.082),sand,ray*.64);
		if(species<3){
			float freckle=dots(vec2(u*6.4,v*rays),.259);
			c=mix(c,dark,freckle);
			if(part==2){
				float eye=blob((UV-vec2(.46,.242))*vec2(1.,1.28),.183);
				c=mix(c,dark,eye);
				a=max(a,eye);
			}
			if(species==1 && male) c=mix(c,dark,.69);
			if(species==2 && male) c=mix(c,red,ink(u-.78,.086));
		}else if(species==3 && male){
			c=mix(red,white,smoothstep(.71,.79,u));
			a=.86+.12*ray;
		}else if((species==4 || species==5) && male){
			c=mix(vec3(.013,.012,.024),blue,max(smoothstep(.9,.96,u),dots(UV*vec2(5.,10.),.163)));
			if(species==4 && (part==2 || part==5)) c=mix(c,red,ink(u-.84,.059));
			sheen=.67;
		}else if(species==6 || species==7){
			c=mix(dark,species==6?sand:white,dots(vec2(u*7.+.35*sin(9.*v),v*rays),species==6?.35:.22));
			if(species==7 && part==1) c=mix(c,blue,ink(fract(v*6.+sin(5.*u)*.2)-.5,.115));
			a=.89;
		}else if(species==8 && part==1){
			c=mix(white,dark,max(ink(u-.56,.063),ink(u-.157,.08)));
		}
		c+=ray*.12;
		if(part==4 || part==6){a*=.79;c*=.87;}
	}
	if(part==0 && species<6){
		c*=.93+.095*sin(34.*x+2.*y)+.046*sin(81.*x-4.*y);
		c+=vec3(.15,.18,.13)*dots(vec2(39.*x+sin(13.*y)*.24,side*11.+sin(x*39.)*.12),.129)*step(-.32,y);
	}
	ALBEDO=c;
	EMISSION=pearl_flash(skin.xy,NORMAL,VIEW,VERTEX,VIEW_MATRIX,vec3(.07,.66,.85),vec3(.04,.91,.52),sheen,.21)+c*.055*radiance;
	ROUGHNESS=.55;
	SPECULAR=.21;
	ALPHA=a;
	if(stream_tint>0 && CAMERA_POSITION_WORLD.y>0.){ ALBEDO*=.74; EMISSION*=.63; }
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,part==0,UV,vec2(37.,52.),15.);
	if(part!=0) ALPHA*=1.-.19*smoothstep(.12,1.,UV.x);
if(net_ready){ EMISSION+=vec3(.61,.38,.01)*(.25+1.-abs(dot(NORMAL,VIEW))); }
}
