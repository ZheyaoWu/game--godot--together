shader_type spatial;
#include "shore_noise.gdshaderinc"
#include "aquatic_print.gdshaderinc"
varying vec2 pos;
void vertex(){
	pos=VERTEX.xz*2.;
}
float line(float limit,float x){
	float aa=max(.002,fwidth(x)*.69);
	return smoothstep(limit-aa,limit+aa,x);
}
// Inlaid seascape in the brass wall roundel.
void fragment(){
	vec2 uv=pos;
	float canvas=field(uv*129.)-.5;
	float sky=field(vec2(uv.x*3.,uv.y*17.));
	vec3 col=mix(vec3(.98,.66,.33),vec3(.18,.38,.44),smoothstep(-.11,.91,uv.y));
	col+=.063*sky;
	col=mix(col,vec3(1.,.885,.56),1.-line(.151,length(uv-vec2(-.39,.41))));
	for(int i=0;i<3;i++){
		float k=float(i);
		float crest=field(vec2(uv.x*4.1,k))*.29+.053*field(vec2(uv.x*23.,k))-.11-.08*k;
		crest+=max(0.,uv.x+.13)*(.34+.046*k);
		col=mix(col,mix(vec3(.29,.41,.39),vec3(.072,.161,.14),k*.5),1.-line(crest,uv.y));
	}
	float wave=field(vec2(uv.x*12.,uv.y*174.));
	vec3 water=mix(vec3(.028,.16,.205),vec3(.14,.49,.52),.76+uv.y*.79+wave*.27);
	water+=vec3(.71,.46,.26)*(1.-smoothstep(.01,.28,abs(uv.x+.39)))*smoothstep(.53,.91,wave);
	col=mix(col,water,1.-line(-.098,uv.y));
	for(int j=0;j<3;j++){
		float k=float(j);
		vec2 p=uv-vec2(.68-k*.125,.225-k*.119);
		float x=p.x*(6.+1.14*k);
		float a=cell(vec2(floor(x),k));
		float y=p.y-.104*a;
		float w=abs(fract(x)-.5);
		float roof=.076-.079*w;
		if(p.x>-.092 && w<.465 && y<roof && y>-.177){
			col=mix(vec3(.92,.72,.48),vec3(.56,.36,.24),a);
			if(y>roof-.026) col=vec3(.53,.131,.045);
			else if(abs(w-.17)<.054 && abs(y+.013)<.019) col=vec3(.08,.12,.1);
		}
	}
	for(int j=0;j<7;j++){
		float x=float(j)*.086-.032;
		vec2 p=uv-vec2(.389+x,-.17+.23*x);
		if(length(p*vec2(21.,4.7+2.*sin(x*39.)))<1.+.16*canvas) col=vec3(.045,.138,.083)*(.94+.38*sin(x*23.));
	}
	if(uv.x>.19 && uv.y<-.168+.09*sky && uv.y>-.153-.46*(uv.x-.19)+.054*sky) col=vec3(.09,.16,.111);
	vec2 boat=uv+vec2(.19,.49);
	if(boat.y>.0 && boat.y<.31 && abs(boat.x-.014)<(.31-boat.y)*.39 && abs(boat.x-.014)>.008) col=vec3(.99,.85,.63);
	if(boat.y<-.01 && boat.y>-.059 && abs(boat.x)<.156+.61*boat.y) col=vec3(.28,.081,.032);
	if(COLOR.r<.5) col=pond_print(.5+.5*uv);
	ALBEDO=col*(.9+.22*canvas+.1*sky);
	ROUGHNESS=.78;
	SPECULAR=.12;
}
