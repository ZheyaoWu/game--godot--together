shader_type spatial;
render_mode cull_disabled;
#define FIN
#include "swim.gdshaderinc"

#include "pearl.gdshaderinc"
// Variable cells follow the sail and break up regular printed dots.
float rosette(vec2 q){
	vec2 cell=floor(q);
	float a=grain_id(cell),b=grain_id(cell+15.);
	vec2 d=fract(q)-.5+.28*(vec2(a,b)-.5);
	d.x+=.26*d.y*sin(23.*a);
	float w=clamp(length(fwidth(q))*.23,.032,.26);
	return 1.-smoothstep(.13+.16*b-w,.13+.16*b+w,length(d));
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a;
	float ray=flex>0. ? UV.y*13. : 0.;
	if(flex>0.){
		float line=pow(abs(cos(ray*3.14159)),12.);
		if(pattern==15||pattern==12||pattern==4) ALBEDO=mix(ALBEDO,ink,smoothstep(.52,.97,lace(fan*19.))*intensity*.76);
		if(pattern==2 || pattern==11 || pattern==8 || pattern==7){
			ALBEDO=mix(ALBEDO,ink,intensity*.78*dots(fan*vec2(29.,37.)+.25*sin(32.*fan.yx),pattern==8?.36:.26));
		}
		ALBEDO=mix(ALBEDO,vec3(.88,.95,1.),.16*line);
		ALPHA+=.21*line*(1.-smoothstep(.8,1.,UV.x));
	}
	if(flex==0. && dot(fan,fan)>.0001){
		float a=(UV.y-.5)*2.;
		float r=length(fan);
		float rib=UV.y*18.+.09*sin(6.*UV.x+9.*a);
		float split=.29*smoothstep(.28,.96,UV.x);
		float ridge=abs(fract(rib+.5)-.5);
		float lines=1.-smoothstep(.012,.083,abs(ridge-split));
		float filaments=sin(31.416*rib+2.*sin(r*24.+a*17.));
		vec3 base=ALBEDO;
		vec2 p=fan;
		float k=0.;
		if(pattern==0){
			k=1.-smoothstep(.039,.049,length(vec2(r-.36,mod(a+.23,.46)-.23)));
		}else if(pattern==1){
			k=smoothstep(.44,.46,r);
		}else if(pattern==2){
			k=rosette(p*vec2(26.,36.)+.28*sin(p.yx*26.));
		}else if(pattern==3){
			base=mix(base,vec3(.05,.15,.74),smoothstep(.12,.58,r));
			base+=vec3(.062,.04,.17)*cos(13.*a+r*6.);
		}else if(pattern==4){
			k=.29*smoothstep(.15,.84,cos(a*18.+r*5.));
			base+=vec3(.36,.13,.17)*smoothstep(.26,.58,r);
		}else if(pattern==5){
			base+=vec3(.05,.41,.64)*pow(abs(sin(a*9.)),10.)*r;
		}else if(pattern==6){
			base+=vec3(.52,.43,.26)*pow(abs(cos(a*21.)),5.);
		}else if(pattern==7){
			k=smoothstep(.49,.75,lace(p*31.));
		}else if(pattern==8){
			vec2 d=p*vec2(14.,17.)+.53*sin(p.yx*24.)+.22*sin(p*46.);
			float veins=lace(d*.82);
			base=mix(vec3(.25,.36,.37),vec3(.86,.116,.035),smoothstep(.08,.34,r));
			base+=vec3(.13,.07,.01)*sin(17.*a+r*11.);
			k=smoothstep(.57,.88,veins+.26*rosette(d));
			base=mix(base,vec3(.017,.35,.72),smoothstep(.66,.83,sin(12.*a+8.*r))*smoothstep(.18,.45,r));
		}else if(pattern==9){
			ALPHA*=.23+.5*lines;
			base+=vec3(.24,.27,.31);
		}else if(pattern==10){
			base=mix(vec3(.98,.035,.006),base,.53*smoothstep(.15,.61,r));
		}else if(pattern==11){
			vec2 grass=p*vec2(29.,35.)+.29*sin(p.yx*21.+p*8.);
			k=rosette(grass);
			base=mix(base,vec3(.005,.21,.95),.35+.24*cos(a*9.+r*4.));
		}else if(pattern==12){
			k=smoothstep(.55,.86,sin(24.*a+1.6*sin(19.*r)+11.*r))*(.54+.46*cos(r*18.+a*4.));
		}else if(pattern==13){
			base+=vec3(.45,.34,.39)*smoothstep(.23,.57,r);
			k=.42*pow(abs(cos(a*8.)),7.);
		}else if(pattern==14){
			base+=vec3(.26,.33,.46)*smoothstep(.52,.6,r);
		}else if(pattern==15){
			base=mix(vec3(.07,.29,.37),base,smoothstep(.15,.51,r));
			k=smoothstep(.58,.88,lace(p*26.));
		}
		ALBEDO=mix(ALBEDO,mix(base,ink,k*smoothstep(.015,.15,r)),intensity);
		ALBEDO*=.93+.116*sin(6.283*rib)+.063*filaments;
		ALBEDO+=.046*lines;
		ALBEDO=mix(vec3(dot(ALBEDO,vec3(.21,.72,.07))),ALBEDO,1.21);
		ALBEDO=max(ALBEDO,vec3(.001));
		ALPHA=mix(pattern==9?.42:.97,ALPHA,smoothstep(.03,.31,UV.x));
		ALPHA*=.95+.05*lines;
	}
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	ALBEDO*=1.04;
	float ribs=pow(abs(cos(atan(fan.y,-fan.x+.00001)*75.+length(fan)*2.)),10.);
	float mirror=pattern==6?.27:(pattern==3 || pattern==5 || pattern==11 || pattern==15?.42:0.);
	float blue=smoothstep(.024,.17,ALBEDO.b-ALBEDO.r);
	float shimmer=mirror*intensity*(pattern==6?1.:blue)*ribs*smoothstep(.06,.26,length(fan));
	vec3 tint=pattern==6?vec3(1.,.89,.71):vec3(.025,.59,1.);
	EMISSION=pearl_flash(fan,NORMAL,VIEW,VERTEX,VIEW_MATRIX,tint,vec3(.31,.23,1.),shimmer,.09*ribs);
	float membrane=flex>0. ? UV.x : smoothstep(.08,.65,length(fan));
	float folds=.5+.5*sin(fan.y*34.+fan.x*8.+phase*.44);
	ALPHA*=1.-.15*membrane*(1.-folds);
	EMISSION+=ALBEDO*.1*radiance;
	if(flex==0.&&pattern>=0){
		float bridge=1.-smoothstep(.047,.19,-fan.x);
		ALBEDO=mix(ALBEDO,caudal(fan+vec2(-.47,.025)),bridge);
		EMISSION*=1.-bridge;
		ALBEDO*=.73+.17*sin(114.*UV.y+6.*UV.x)+.13*folds;
		ALBEDO=ALBEDO/(1.+.36*ALBEDO);
	}
	ROUGHNESS=.69; SPECULAR=.13;
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,false,UV,vec2(34.,48.),20.);
	ALPHA*=1.-.19*smoothstep(.12,1.,UV.x);
}
