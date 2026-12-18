shader_type spatial;
render_mode cull_disabled;
#include "swim.gdshaderinc"
void fragment(){
	vec2 p=pigment;
	float x=p.x,y=p.y;
	float flank=1.-smoothstep(.08,.25,x);
	vec3 c=COLOR.rgb;
	vec3 pearl=vec3(.87,.91,1.);
	float streak=1.-smoothstep(.004,.016,abs(y-.026+.037*x));
	if(pattern==0){
		float a=length((p-vec2(-.24,.023))*vec2(1.,1.5));
		float b=length(p-vec2(.018,-.014));
		c=mix(c,accent,1.-smoothstep(.056,.065,min(a,b)));
		c=mix(c,ink,1.-smoothstep(.032,.037,length(p-vec2(-.11,.06))));
	}else if(pattern==1){
		c=mix(c,vec3(.015,.022,.09),1.-smoothstep(-.11,-.085,x-.35*y));
	}else if(pattern==2){
		c=mix(c,accent,streak*flank);
		c=mix(c,ink,dots(p*vec2(20.,35.),.21)*flank);
	}else if(pattern==3){
		c=mix(c,accent,.84*flank*(.5+.5*cos(10.*x+12.*y)));
		c+=vec3(.17,.08,.4)*streak;
	}else if(pattern==4){
		c=mix(c,accent,.66*flank);
		c=mix(c,ink,flank*(1.-smoothstep(.09,.26,lace(p*21.))));
	}else if(pattern==5){
		c+=vec3(.035,.28,.72)*streak+vec3(.08,.18,.31)*smoothstep(.03,.12,y);
	}else if(pattern==6){
		c=mix(c,pearl,.49+.23*streak);
	}else if(pattern==7){
		c=mix(accent,ink,smoothstep(.48,.69,lace(p*27.))*flank);
	}else if(pattern==8){
		vec2 tile=p*vec2(21.,28.)+.34*sin(34.*p.yx);
		float h=grain_id(floor(tile));
		vec3 glass=mix(accent,vec3(.87,.18,.035),smoothstep(.48,.76,h));
		float rim=smoothstep(.33,.46,max(abs(fract(tile.x)-.5),abs(fract(tile.y)-.5)));
		c=mix(c,mix(glass,ink,rim),flank*.91);
	}else if(pattern==9){
		c=mix(c,pearl,.53);
		c+=vec3(.12,.22,.21)*streak;
	}else if(pattern==10){
		c=mix(c,accent,.28+.33*streak);
	}else if(pattern==11){
		c=mix(c,vec3(.012,.046,.18),flank*.77);
		c+=vec3(.01,.44,.78)*streak*flank;
	}else if(pattern==12){
		c=mix(c,ink,smoothstep(.36,.68,sin(65.*x+sin(28.*y)))*flank);
	}else if(pattern==13){
		c=mix(c,pearl,.35+.36*dots(p*16.,.27));
	}else if(pattern==14){
		c=mix(c,ink,flank);
		c+=vec3(.11,.13,.16)*streak;
	}else if(pattern==15){
		c=mix(c,accent,flank*dots(p*19.,.32));
		c+=pearl*dots(p*36.,.16)*flank;
	}
	ALBEDO=mix(COLOR.rgb,c,intensity);
	ROUGHNESS=(pattern==5 || pattern==6) ? .24 : .58;
}
