shader_type spatial;
#include "aquatic_print.gdshaderinc"
uniform float panel_index;
uniform vec2 canvas_size;
varying vec2 sheet;
void vertex(){
	sheet=VERTEX.xy*vec2(1.,-1.)/canvas_size+.5;
}
float stroke(vec2 p,vec2 a,vec2 b){
	vec2 line=b-a;
	return length((p-a)-line*clamp(dot(p-a,line)/dot(line,line),0.,1.));
}
void fragment(){
	bool silk=panel_index<2.5;
	vec2 p=sheet;
	if(silk) p.x=(p.x+panel_index)/3.;
	float grain=sin(427.*p.x)*sin(597.*p.y);
	vec3 c=mix(vec3(.1,.37,.51),vec3(.99,.67,.29),smoothstep(.0,.64,p.y));
	if(silk) c=mix(vec3(.96,.81,.52),vec3(.72,.64,.37),p.y);
	float sun=length((p-vec2(.68,.32))*vec2(silk?1.:1.72,1.));
	c=mix(c,vec3(1.,.81,.41),1.-smoothstep(.085,.089,sun));
	for(int i=0;i<4;i++){
		float f=float(i);
		float ridge=.48+f*.104+.083*sin(9.*p.x+f)+.039*sin(21.*p.x-2.*f)+.008*sin(73.*p.x);
		vec3 pine=mix(vec3(.26,.51,.49),vec3(.016,.091,.12),f/3.);
		c=mix(c,pine,smoothstep(ridge,ridge+.006,p.y));
	}
	if(silk){
		for(int j=0;j<14;j++){
			float t=float(j)/14.;
			vec2 a=vec2(.09+.76*t,.85-.56*sqrt(t+.01)+.044*sin(t*8.));
			vec2 b=a+vec2(.073,-.112+.061*sin(t*68.));
			if(stroke(p,a,b)<.003 || stroke(p,a,vec2(.09+.76*(t+.072),.85-.56*sqrt(t+.082)+.044*sin((t+.072)*8.)))<.009-.006*t) c=vec3(.17,.054,.024);
			vec2 q=p-b;
			if(length(q)<.023+.007*cos(atan(q.y,q.x)*5.)) c=mix(vec3(.69,.073,.068),vec3(1.,.48,.34),length(q)*32.);
			if(length(q)<.006) c=vec3(1.,.75,.22);
		}
		if(min(min(sheet.x,1.-sheet.x)*.33,min(p.y,1.-p.y))<.007) c=vec3(.58,.29,.052);
	}else if(p.y>.71+.025*sin(p.x*9.)){
		float glint=sin(p.y*213.+sin(p.x*38.));
		c=mix(vec3(.04,.19,.25),vec3(.98,.49,.13),exp(-abs(p.x-.68)*11.)*(.68+.3*glint));
	}
	if(panel_index>4.5){
		// A pale moon and a forest of kelp cut from indigo paper.
		c=mix(vec3(.06,.12,.28),vec3(.31,.62,.66),p.y);
		if(length((p-vec2(.47,.38))*vec2(1.88,1.))<.226) c=vec3(.99,.9,.69);
		for(int k=0;k<9;k++){
			float n=float(k);
			float t=1.-p.y;
			float stem=.12*n+.033*sin(t*6.+n);
			vec2 q=vec2(p.x-stem,t);
			float bud=floor(t*10.);
			q.y=fract(t*10.)-.5;
			q.x*=cos(bud*3.14)*13.;
			if(t<.52+.26*sin(n*5.) && (abs(q.x)<.075 || length(vec2((q.x-.5)*.91,q.y-.5*q.x+.25)*vec2(1.,2.4))<.48)) c=mix(vec3(.021,.083,.18),vec3(.18,.47,.44),.5+.5*cos(n*2.));
		}
	}else if(panel_index>3.5) c=pond_print(p);
	ALBEDO=pow(c,vec3(1.45))*(1.+.061*grain+.036*sin(157.*p.y+sin(p.x*103.)));
	ROUGHNESS=.73;
}
