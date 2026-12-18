shader_type spatial;
render_mode cull_disabled;
#define FIN
#include "swim.gdshaderinc"

void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a;
	float ray=flex>0. ? UV.y*13. : 0.;
	if(flex>0.){
		float line=pow(abs(cos(ray*3.14159)),12.);
		ALBEDO=mix(ALBEDO,vec3(.88,.95,1.),.28*line);
		ALPHA+=.21*line*(1.-smoothstep(.8,1.,UV.x));
	}
	if(flex==0. && dot(fan,fan)>.0001){
		float a=atan(fan.y,-fan.x);
		float r=length(fan);
		float lines=pow(abs(cos(a*79.+r*2.)),14.);
		vec3 base=ALBEDO;
		vec2 p=fan;
		float k=0.;
		if(pattern==0){
			k=1.-smoothstep(.039,.049,length(vec2(r-.36,mod(a+.23,.46)-.23)));
		}else if(pattern==1){
			k=smoothstep(.44,.46,r);
		}else if(pattern==2){
			k=dots(p*vec2(27.,43.)+sin(23.*p.yx)*.28,.28);
		}else if(pattern==3){
			base=mix(base,vec3(.05,.15,.74),smoothstep(.12,.58,r));
			k=smoothstep(.85,.96,cos(r*42.+a*3.));
		}else if(pattern==4){
			k=.64*smoothstep(.15,.84,cos(a*18.+r*5.));
			base+=vec3(.36,.13,.17)*smoothstep(.26,.58,r);
		}else if(pattern==5){
			base+=vec3(.05,.41,.64)*pow(abs(sin(a*9.)),10.)*r;
		}else if(pattern==6){
			base+=vec3(.52,.43,.26)*pow(abs(cos(a*21.)),5.);
		}else if(pattern==7){
			k=smoothstep(.49,.75,lace(p*31.));
		}else if(pattern==8){
			vec2 tile=p*vec2(13.,16.)+.29*sin(p.yx*22.);
			float h=grain_id(floor(tile));
			base=mix(base,vec3(.93,.23,.054),step(.56,h));
			k=1.-smoothstep(.032,.115,min(abs(fract(tile.x)-.5),abs(fract(tile.y)-.5)));
		}else if(pattern==9){
			ALPHA*=.23+.5*lines;
			base+=vec3(.24,.27,.31);
		}else if(pattern==10){
			base=mix(base,ink,.42*smoothstep(.15,.61,r));
		}else if(pattern==11){
			k=dots(p*vec2(22.,29.)+.38*sin(p.yx*26.),.33);
		}else if(pattern==12){
			k=smoothstep(.29,.56,sin(24.*a+1.6*sin(19.*r)+11.*r));
		}else if(pattern==13){
			base+=vec3(.45,.34,.39)*smoothstep(.23,.57,r);
			k=.42*pow(abs(cos(a*8.)),7.);
		}else if(pattern==14){
			base+=vec3(.26,.33,.46)*smoothstep(.52,.6,r);
		}else if(pattern==15){
			base=mix(base,vec3(.01,.07,.29),smoothstep(.02,.32,r));
			base+=vec3(.86,.74,.49)*dots(p*29.,.21);
			base+=vec3(.06,.39,.53)*smoothstep(.76,.99,cos(a*6.+r*18.));
		}
		ALBEDO=mix(ALBEDO,mix(base,ink,k*smoothstep(.015,.15,r)),intensity);
		ALBEDO+=.14*lines;
		ALPHA*=.82+.18*lines;
	}
	ROUGHNESS=.43;
}
