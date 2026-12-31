shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float day;
uniform float gold;
uniform float rain;
uniform float metre = 6.8;
varying vec3 normal_world;
float rand2(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1031,.11369,.13787));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float grain(vec2 u){
	vec2 id=floor(u), r=fract(u);
	r=r*r*(3.-2.*r);
	return mix(mix(rand2(id),rand2(id+vec2(1,0)),r.x),mix(rand2(id+vec2(0,1)),rand2(id+vec2(1)),r.x),r.y);
}

varying vec3 land;
varying flat float kind;
varying vec3 local;
uniform vec3 sun_dir=vec3(.55,.71,.4);
void vertex(){
	kind=INSTANCE_CUSTOM.x;
	local=VERTEX;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz/metre;
	if(kind==1.){
		// Fractured granite headlands. Broader ledges at the foot of the cliffs.
		float shelf=grain(p.xz*.54+p.y*.14);
		float fault=grain(p.xy*vec2(.34,1.27)+p.z);
		float ridge=COLOR.g>COLOR.r?.032:.175;
		VERTEX+=NORMAL*(shelf+.5*fault-.74)*ridge;
		VERTEX.xz*=1.+.09*(1.-smoothstep(-.13,.33,VERTEX.y));
	}
	land=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz/metre;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	float range_m=length(VERTEX)/metre;
	vec3 n=normalize(normal_world);
	vec3 geometric=normalize(cross(dFdx(land),dFdy(land)));
	if(kind==1.) n=normalize(n*.41+geometric*sign(dot(n,geometric))*.59);
	float sun=max(0.,dot(n,sun_dir));
	vec3 rock=COLOR.rgb*(.32+sun*.95+.09*n.y);
	vec2 q=vec2(land.x*.82-land.z*.57,land.x*.57+land.z*.82)+land.y*vec2(.32,.47);
	float weather=grain(land.xy*vec2(.53,1.64)+land.z*.77);
	float brush=grain(q*1.38);
	float high=grain(q*3.41);
	if(kind==1.){
		float cloud=grain(q*.097);
		float bed=land.y*.91-land.x*.22+land.z*.038+weather*.33;
		float stratum=abs(fract(bed+weather*.48+brush*.28)-.5);
		float seam=(1.-smoothstep(.02,.087,stratum))*(1.-smoothstep(.21,1.,fwidth(bed)));
		float split=1.-smoothstep(.005,.048,abs(brush+.19*high-.57));
		float chips=grain(land.xy*4.7+land.z*vec2(.4,.77));
		rock*=.25+.51*weather+.26*brush+.31*high+.37*chips-.17*seam-.21*split;
		float plants=smoothstep(.84,1.42,n.y+.31*weather+.22*brush);
		vec3 moss=mix(vec3(.038,.063,.016),vec3(.16,.188,.049),weather);
		if(COLOR.g>COLOR.r){
			rock*=.19+.54*brush+.62*high+.34*weather;
			rock*=.64+.52*grain(q*.58);
		}else rock=mix(rock,moss*(.25+.79*sun),plants*.84);
		rock*=.53+.71*cloud;
	}else if(kind==2.){
		float rim=smoothstep(.15,.65,length(local));
		rock=COLOR.rgb*(.36+.73*rim+.56*high+.5*weather);
	}else if(kind==3.){
		float floor_y=fract((local.y+.5)*round(length(MODEL_MATRIX[1].xyz)/metre/2.95));
		float occlusion=1.-smoothstep(.74,1.,floor_y)*.52;
		float trim=1.-smoothstep(.19,.49,abs(local.x));
		rock*=occlusion*(.68+.17*trim+.29*brush+.08*high);
		float shadow=grain(q*.37)*.69+high*.31;
		rock*=(.63+.37*smoothstep(-.48,-.14,local.y))*(.63+.37*smoothstep(.25,.57,shadow));
	}else if(kind==4.){
		vec2 tile=land.xz*vec2(4.3,3.1);
		float flute=sin(6.283*tile.x)*.12;
		rock*=.78+.26*rand2(floor(tile))+(flute-.27*step(.85,fract(tile.y)))*(1.-smoothstep(.23,.7,length(fwidth(tile))));
	}else if(kind==5.){
		rock=mix(rock*.32,vec3(.145,.213,.226),smoothstep(-.45,.5,local.y)*.61);
	}
	vec3 lit=rock*mix(vec3(.064,.104,.22),vec3(1.),day);
	if(kind==5.) lit+=vec3(.97,.52,.166)*(1.-day)*.73;
	lit*=mix(vec3(1.),vec3(1.32,.76,.48),gold);
	vec3 haze=mix(vec3(.037,.069,.145),vec3(.39,.55,.72),day);
	haze=mix(haze,vec3(.88,.48,.25),gold);
	float air=1.-exp(-pow(range_m*(.00193+rain*.003),1.97));
	air+=.23*smoothstep(186.,314.,range_m)*(1.-air);
	ALBEDO=mix(lit,haze,air)*(1.-.38*rain);
}
