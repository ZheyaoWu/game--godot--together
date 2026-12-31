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
		float head=smoothstep(.11,.41,x+.013*sin(y*93.));
		float silver=pattern==10 ? .06 : (pattern==14 || pattern==3 ? .22 : .68);
		c=mix(c,vec3(.39,.34,.235)+.07*streak,head*silver);
		c=mix(c,vec3(.56,.51,.41),.26*smoothstep(.03,.16,-y));
		c*=1.-.54*smoothstep(.026,.158,y);
		float pigment_edge=.5+.5*cos(42.*x+2.3*sin(y*44.));
		if(pattern==2||pattern==11){
			float wedge=abs(y+.04-.055*x);
			c=mix(c,ink,.83*flank*(1.-smoothstep(.002,.021+.044*smoothstep(-.39,-.11,x),wedge)));
			c+=accent*.48*flank*streak;
		}
		if(pattern==15||pattern==0||pattern==8){
			float fleck=dots(18.*p+.26*sin(40.*p.yx),.185);
			c=mix(c,vec3(.003,.019,.044),fleck*flank*pigment_edge);
			c+=vec3(.008,.31,.23)*flank*pow(pigment_edge,5.)*smoothstep(.02,.08,y);
		}
		if(pattern==10)c=mix(c,vec3(.81,.009,.003),.58);
		if(pattern==7)c=mix(c,vec3(.01,.03,.014),flank*.65*smoothstep(.61,.84,lace(p*24.)));
		if(pattern==14||pattern==1)c*=.22+.78*smoothstep(-.118,-.06,x+.011*sin(y*85.));
		c+=vec3(.12,.17,.19)*streak*(.32+.46*flank);
	}
	float socket=length(p-vec2(.34,.052));
	c*=.45+.55*smoothstep(.039,.071,socket);
	c*=.82+.18*smoothstep(-.149,-.045,y);
	ALBEDO=mix(COLOR.rgb,c,intensity);
	float gill=length((p-vec2(.224,-.008))*vec2(1.,.76));
	float blush=(1.-smoothstep(.036,.092,gill))*.23;
	ALBEDO=mix(ALBEDO,vec3(.66,.22,.135),blush);
	ALBEDO+=vec3(.065,.12,.15)*(1.-smoothstep(.003,.016,abs(gill-.078)))*smoothstep(-.07,.038,y);
	float lateral=flank*(1.-smoothstep(.075,.16,abs(y)));
	// Structural colour follows the strain's pattern, never the warm patches.
	float mask=0.;
	vec3 face_tint=vec3(.035,.67,.92);
	vec3 edge_tint=vec3(.09,.11,.96);
	float cool=smoothstep(.0,.16,c.b-c.r);
	float bright=smoothstep(.04,.3,max(c.b,max(c.r,c.g)));
	float saddle=smoothstep(-.08,.055,y)*(1.-smoothstep(.107,.17,y))*flank;
	float patch=1.-smoothstep(.039,.094,length((p-vec2(.103,.04))*vec2(1.,1.5)));
	if(pattern==0){
		mask=(.36*patch+.48*streak*flank+.16*saddle)*cool;
		face_tint=vec3(.02,.93,.59);
	}else if(pattern==1 || pattern==14){
		mask=.31*(streak+patch)*smoothstep(-.1,.01,x);
	}else if(pattern==2 || pattern==11){
		mask=.64*streak*flank+.24*patch+.19*saddle*cool;
	}else if(pattern==3 || pattern==5){
		face_tint=pattern==3?vec3(.41,.1,.91):vec3(.006,.53,.94);
		edge_tint=pattern==3?vec3(.028,.33,.97):vec3(.039,.04,.93);
		mask=bright*(.5*lateral+.32*saddle+.32*streak);
	}else if(pattern==6 || pattern==9 || pattern==13){
		face_tint=pattern==13?vec3(1.,.55,.64):vec3(.99,.91,.72);
		edge_tint=vec3(.42,.75,1.);
		mask=(.34*lateral+.26*saddle+.3*streak)*(pattern==9?.43:1.);
	}else if(pattern==7 || pattern==12){
		face_tint=vec3(.99,.61,.06);
		edge_tint=vec3(.41,.91,.27);
		mask=smoothstep(.1,.56,c.r)*(.43*lateral+.23*saddle);
	}else if(pattern==15){
		mask=flank*bright*(.24*cool+.65*dots(p*36.,.16));
	}else if(pattern==8 || pattern==4){
		mask=.38*cool*(saddle+streak*flank);
	}
	float glints=smoothstep(-.47,-.27,x)*(1.-smoothstep(.14,.32,x));
	ALBEDO=mix(vec3(dot(ALBEDO,vec3(.21,.72,.07))),ALBEDO,1.26);
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	// The arc follows the same staggered surface coordinates as the mesh.
	// Fade the fine groove and its bevel together below pixel resolution.
	float resolved=1.-smoothstep(.21,.85,length(fwidth(UV)));
	float scutes=glints*resolved;
	vec2 cell=UV;
	cell.x+=.5*mod(floor(cell.y),2.);
	float across=fract(cell.y)-.5;
	cell.x+=.2-1.32*across*across;
	float arc=fract(cell.x);
	float cover=1.-smoothstep(.30,.5,abs(across));
	float seam=(1.-smoothstep(.012,.105,min(arc,1.-arc)))*cover;
	float bevel=(1.-smoothstep(.018,.128,abs(arc-.166)))*cover;
	float grain=grain_id(floor(cell))-.5;
	float height=(.24*bevel-.15*seam)*scutes;
	vec3 pu=dFdx(VERTEX);
	vec3 pv=dFdy(VERTEX);
	vec3 u=cross(pv,NORMAL);
	vec3 v=cross(NORMAL,pu);
	float area=dot(pu,u);
	vec3 gradient=u*dFdx(height)+v*dFdy(height);
	NORMAL=normalize(NORMAL-.0028*sign(area)*gradient/max(abs(area),.00000001));
	ALBEDO=lacquer(max(ALBEDO,vec3(.002)),p,NORMAL,VIEW,y*5.8,0.)*.89;
	ALBEDO*=1.+scutes*(.17*grain-.34*seam-.12*abs(across)+.13*bevel);
	ALBEDO+=vec3(.026,.048,.061)*bevel*scutes*(.74+grain);
	if(adult_dam){
		vec2 mark=(p-vec2(-.164,-.086))/mix(vec2(.051,.034),vec2(.088,.058),gravid);
		float patch_edge=length(mark)+.11*sin(119.*p.y)+.1*cos(144.*p.x);
		ALBEDO=mix(ALBEDO,vec3(.046,.016,.018),(.44+.48*gravid)*(1.-smoothstep(.58,1.25,patch_edge)));
	}
	EMISSION=pearl_flash(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,face_tint,edge_tint,mask*intensity*1.12,glints*bright*(pattern==10?.1:.37));
	if(pattern>=0){
		float zone=glints*bright;
		float veil=mask*.47;
		float points=.24*zone;
		if(pattern==0){ veil*=cool; points*=cool; }
		if(pattern==1||pattern==14){
			float shoulder=smoothstep(-.05,.13,x);
			veil*=shoulder; points*=shoulder;
			if(pattern==14) face_tint=vec3(.51,.68,.91);
		}
		if(pattern==2||pattern==11){
			veil+=.15*saddle*cool;
			edge_tint=pattern==2?vec3(.23,.82,.46):vec3(.17,.09,.97);
		}
		if(pattern==3||pattern==5){ veil+=.18*saddle; points*=1.54; }
		if(pattern==4||pattern==8){
			face_tint=pattern==4?vec3(1.,.42,.58):vec3(.17,.84,.73);
			edge_tint=pattern==4?vec3(.63,.31,.81):vec3(.12,.32,.84);
			veil+=.11*zone; points*=.5+.68*cool;
		}
		if(pattern==6) veil+=.17*lateral;
		if(pattern==7||pattern==12) points*=smoothstep(.08,.38,c.r);
		if(pattern==9) points*=.36;
		if(pattern==10){
			face_tint=vec3(1.,.22,.045); edge_tint=vec3(1.,.39,.13);
			veil=.052*saddle; points*=.32;
		}
		if(pattern==13) edge_tint=vec3(.85,.39,.66);
		if(pattern==15){ points=zone*(.27+.79*cool); veil+=.16*saddle*cool; }
		EMISSION*=.78;
		EMISSION+=scale_satin(p,NORMAL,VIEW,VERTEX,VIEW_MATRIX,face_tint,edge_tint,veil,points,1.)*intensity;
		float bridge=1.-smoothstep(-.52,-.398,x);
		ALBEDO=mix(ALBEDO,caudal(p),bridge);
		ALBEDO/=1.+.32*ALBEDO;
		NORMAL=normalize(mix(NORMAL,VIEW,.81*bridge));
		EMISSION*=1.-bridge;
	}
	float tooth=clay_grain(p.xy); ALBEDO*=1.+.105*tooth; ROUGHNESS=.59-scutes*(.16*bevel+.095*grain);
	SPECULAR=.22+.18*scutes;
	vec3 source_dir=(VIEW_MATRIX*vec4(key_light.xyz,distant_key?0.:1.)).xyz-(distant_key?vec3(0.):VERTEX);
	wet_skin(ALBEDO,NORMAL,ROUGHNESS,EMISSION,VIEW,VERTEX,normalize(source_dir+vec3(.00001)),key_rgb*key_light.w*radiance,true,vec2(0.),vec2(34.,48.),16.);
}
