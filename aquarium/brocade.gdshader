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
// Water lilies on a horizontal silk panel, with brass-coloured ripples.
vec3 lily_pool(vec2 p){
	float weave=sin(81.*p.y+sin(17.*p.x)+.5*sin(49.*p.x));
	vec3 c=mix(vec3(.22,.52,.55),vec3(.02,.16,.21),p.y);
	c+=vec3(.17,.12,.068)*smoothstep(.71,.99,weave)*(.57+.37*sin(p.x*12.+p.y*43.));
	for(int i=0;i<14;i++){
		float a=float(i)*2.4;
		vec2 q=p-vec2(.48+.47*sin(a),.54+.38*cos(a*2.3));
		q*=vec2(1.32,2.31);
		float radius=.122+.048*sin(a*.78);
		float theta=atan(q.y,q.x+.00001)+a;
		float r=length(q);
		if(r<radius && cos(theta)<.96){
			vec3 leaf=mix(vec3(.13,.32,.27),vec3(.57,.71,.37),.5+.46*sin(a*3.));
			c=leaf*(.75+.21*r/radius+.08*cos(theta*12.));
			if(r>radius-.007) c+=vec3(.19,.16,.08);
		}
	}
	for(int k=0;k<3;k++){
		vec2 origin=k==0?vec2(.32,.67):(k==1?vec2(.73,.43):vec2(.21,.28));
		vec2 d=(p-origin)*vec2(1.64,1.)*(1.+.28*float(k));
		float wave=length(d*vec2(1.,3.));
		if(abs(wave-.278)<.006 && d.y>0.) c=vec3(.98,.77,.45);
		for(int j=0;j<11;j++){
			float angle=float(j)*2.4;
			vec2 axis=vec2(cos(angle),sin(angle)*.5-.32);
			vec2 q=d-axis*.105;
			vec2 u=normalize(axis);
			float petal=length(vec2(dot(q,u),dot(q,vec2(-u.y,u.x))*2.4));
			if(petal<.091) c=mix(vec3(.91,.39,.39),vec3(1.,.96,.84),smoothstep(.02,.15,length(d)));
		}
		if(length(d*vec2(1.,1.56))<.043) c=vec3(1.,.72,.16);
	}
	return c;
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
	if(panel_index>5.5){
		c=lily_pool(p);
	}else if(panel_index>4.5){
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
