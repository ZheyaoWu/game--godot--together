shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float quiet;
varying vec3 pos;
varying vec3 local;
varying vec3 norm;
varying flat vec4 info;
float hash(vec2 p){return fract(sin(dot(p,vec2(27.34,74.56)))*13754.17);}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*.2+vec3(0.,4.368,0.);
	norm=MODEL_NORMAL_MATRIX*NORMAL;
	info=INSTANCE_CUSTOM;
	local=VERTEX;
}
void fragment(){
	vec3 n=normalize(norm);
	vec2 uv=vec2(abs(n.z)>.5?pos.x:pos.z,pos.y)/vec2(.85+info.r*.67,1.63+info.g*.34);
	vec2 id=floor(uv);
	vec2 edge=abs(fract(uv)-.5);
	vec2 aa=min(fwidth(uv)*.44,vec2(.29));
	vec2 panes=1.-smoothstep(vec2(.34,.29)-aa,vec2(.34,.29)+aa,edge);
	float window=panes.x*panes.y;
	float fac=hash(id+info.xy*17.);
	float strip=hash(vec2(id.y,info.r));
	float lights=1.-smoothstep(.11,.9,day-gold*.31);
	vec3 warm=mix(vec3(.98,.46,.146),vec3(1.,.86,.52),hash(floor(id*.5)));
	if(strip>.68) warm=vec3(.56,.83,1.);
	vec3 wall=mix(vec3(.009,.013,.032),mix(vec3(.105,.17,.27),vec3(.49,.54,.58),info.g),day);
	wall*=.64+.39*info.r+.3*n.z;
	float glass=.48+.3*info.b+.12*fac+.16*strip;
	vec3 c=wall*mix(.62,glass,window);
	float level=smoothstep(-40.,22.,pos.y);
	vec3 sky=mix(vec3(.032,.098,.153),vec3(.53,.82,.99),level*.87);
	sky+=vec3(.18,.134,.098)*smoothstep(.41,.75,sin(.23*pos.y+info.r*21.))*level;
	vec3 stone=mix(vec3(.22,.32,.4),vec3(.98,.75,.5),info.r)*(.6+.31*level);
	if(info.b>.53){
		float mullion=1.-smoothstep(.36,.49,edge.x);
		stone=mix(sky*.44,sky,mullion*(.74+panes.y*.26));
	}else if(info.b<.23){
		stone*=.79+.26*panes.y;
	}
	vec3 sunlit=mix(stone,sky*(.64+fac*.33),window);
	c=mix(c,sunlit*(.79+.24*n.z),day*.89);
	c+=gold*window*vec3(.56,.21,.06)*info.b*max(0.,n.z);
	// Shaded reveals and blinds. Keep fine detail below the pixel limit.
	float fine=1.-smoothstep(.13,.64,max(aa.x,aa.y)*2.);
	float reveal=smoothstep(.195,.3,edge.y);
	float blind=step(.67,hash(id+info.y*64.))*smoothstep(.13,.3,fract(uv.y)-.27);
	c*=1.-fine*window*(.26*reveal+.29*blind);
	c+=fine*window*day*vec3(.08,.125,.147)*smoothstep(.27,.34,edge.x);
	float lit=smoothstep(.65,.72,fac*.79+strip*.45+.041*sin(TIME*.11+fac*98.));
	vec3 led=info.g<.28?vec3(.025,.71,1.):info.g<.52?vec3(.32,.14,1.):info.g<.78?vec3(.035,.99,.8):vec3(1.,.1,.37);
	warm=mix(warm,vec3(.11,.49,.98),step(.55,info.r)*.67);
	c+=warm*window*lit*lights*(.22+.43*info.b)*(1.-.76*quiet);
	float led_level=lights*(1.-.69*quiet);
	float line=abs(n.z)>.5?local.x:local.z;
	float vertical=pow(abs(2.*line),12.);
	float scroll=pos.y*.17+line*3.9+info.b*17.-TIME*.32;
	float pulse=.55+.45*cos(scroll);
	if(info.g>.35 && abs(n.y)<.5){
		float band=pow(max(0.,cos(scroll*1.6)),6.);
		float matrix=smoothstep(.17,.94,band)*window*step(.47,info.b);
		c+=led*led_level*(.018+.105*vertical+.21*matrix+.062*pulse*window);
	}
	if(abs(n.y)>.5) c=wall*.55+day*vec3(.095,.092,.085);
	if(abs(n.x)>.5) c*=.69;
	if(info.b>.69 && abs(n.y)<.5){
		c+=window*day*vec3(.045,.09,.126)*(.6+.4*sin(pos.y*.22+pos.x*.05));
	}
	if(info.a>.24 && info.a<.45) c=mix(vec3(.4,.53,.65),led*(1.08+.96*pulse),led_level);
	if(info.a>.45 && info.a<.5) c=info.rgb*(.076+.73*day)*(.69+.27*n.y+.16*n.z);
	if(info.a>.5) c=mix(vec3(.93,.46,.102),vec3(.24,.68,1.),step(.61,info.g))*(.22+lights);
	if(info.a>.9) c=vec3(1.,.025,.013)*(.68+.32*sin(TIME*2.7+info.r*10.));
	float fog=smoothstep(68.,485.,length(VERTEX)*.2);
	vec3 haze=mix(vec3(.055,.078,.19),vec3(.54,.685,.78),day);
	haze=mix(haze,vec3(.68,.34,.27),gold);
	ALBEDO=mix(c,haze,clamp(.76*fog+.19*rain+.014*quiet,0.,.96));
}
