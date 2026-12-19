shader_type spatial;
render_mode cull_disabled;
#include "swim.gdshaderinc"
#include "pearl.gdshaderinc"
void fragment(){
	vec2 p=pigment;
	float x=p.x,y=p.y;
	float flank=1.-smoothstep(.08,.25,x);
	vec3 c=COLOR.rgb;
	if(pattern>=0){
		float depth=smoothstep(-.125,.05,y);
		vec3 low=vec3(.64,.56,.41);
		if(pattern==10 || pattern==14) low*=.36;
		c=mix(low,mix(c,vec3(.33,.34,.3),.13),depth);
	}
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
		c=mix(c,ink,dots(p*vec2(20.,35.),.15)*flank*.45);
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
		c=mix(c,mix(accent,ink,smoothstep(.41,.63,lace(p*38.))),flank);
	}else if(pattern==8){
		c=mix(vec3(.57,.49,.34),vec3(.035,.16,.19),flank);
		c+=vec3(.085,.28,.32)*flank*(.28+.72*streak);
		c=mix(c,ink,.72*smoothstep(.68,.92,sin(38.*x+sin(33.*y)))*flank*(1.-smoothstep(.025,.09,abs(y))));
	}else if(pattern==9){
		c=mix(c,vec3(.64,.84,.88),.53);
		c=mix(c,vec3(.63,.36,.27),.48*(1.-smoothstep(.04,.16,length(p-vec2(.04,-.09)))));
		c+=vec3(.12,.22,.21)*streak;
	}else if(pattern==10){
		c=mix(c,accent,.28+.33*streak);
	}else if(pattern==11){
		c=mix(c,vec3(.012,.046,.18),flank*.77);
		c+=vec3(.01,.44,.78)*streak*flank;
	}else if(pattern==12){
		c=mix(c,ink,smoothstep(.36,.68,sin(65.*x+sin(28.*y)))*flank);
	}else if(pattern==13){
		c=mix(c,pearl,.45+.23*streak);
	}else if(pattern==14){
		c=mix(c,ink,flank);
		c+=vec3(.11,.13,.16)*streak;
	}else if(pattern==15){
		c=mix(c,accent,flank*.48*smoothstep(.6,.88,lace(p*23.)));
		c+=pearl*.38*dots(p*36.,.16)*flank;
	}
	if(pattern>=0){
		float head=smoothstep(.06,.39,x);
		float silver=pattern==10 ? .06 : (pattern==14 || pattern==3 ? .22 : .68);
		c=mix(c,vec3(.57,.48,.33)+.15*streak,head*silver);
		c=mix(c,vec3(.75,.71,.61),.39*smoothstep(.03,.16,-y));
		c*=1.-.33*smoothstep(.035,.17,y);
		vec2 scale=p*vec2(27.,39.);
		scale.x+=.5*mod(floor(scale.y),2.);
		float lip=length((fract(scale)-.5)*vec2(.85,1.));
		float sheen=smoothstep(.27,.41,lip)*(1.-smoothstep(.41,.51,lip));
		float resolved=1.-smoothstep(.48,1.36,length(fwidth(p)*vec2(27.,39.)));
		c+=resolved*vec3(.6,.87,1.)*(.032+.09*grain_id(floor(scale)))*sheen*(1.-head);
		c+=vec3(.12,.17,.19)*streak*(.32+.46*flank);
	}
	ALBEDO=mix(COLOR.rgb,c,intensity);
	float gill=length((p-vec2(.224,-.008))*vec2(1.,.76));
	float blush=(1.-smoothstep(.036,.092,gill))*.23;
	ALBEDO=mix(ALBEDO,vec3(.66,.22,.135),blush);
	ALBEDO+=vec3(.065,.12,.15)*(1.-smoothstep(.003,.016,abs(gill-.078)))*smoothstep(-.07,.038,y);
	float lateral=flank*(1.-smoothstep(.075,.16,abs(y)));
	float mask=(.53*streak+.14*lateral)*intensity;
	float glints=smoothstep(-.47,-.27,x)*(1.-smoothstep(.14,.32,x));
	ALBEDO=mix(vec3(dot(ALBEDO,vec3(.21,.72,.07))),ALBEDO,1.075);
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	ALBEDO=lacquer(max(ALBEDO,vec3(.002)),p,NORMAL,VIEW,y*5.8,glints)*.89;
	EMISSION=pearl_flash(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,ALBEDO,mask,glints);
	ROUGHNESS=.32;
	SPECULAR=.26;
}
