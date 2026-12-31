shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
uniform vec4 dye:source_color;
uniform bool boot;
uniform bool jacket;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 q=vec2(UV.x*1.12,p.y);
	vec2 grid=q*vec2(455.,654.);
	float resolve=1.-smoothstep(.32,1.1,length(fwidth(grid)));
	float twill=sin(6.283*(grid.x+grid.y))*.133+cos(3.14159*grid.y)*.12;
	float seam=min(abs(UV.x-.25),abs(UV.x-.75));
	float aa=1.-smoothstep(.003,.009,length(fwidth(q)));
	float stitch=(1.-smoothstep(.0005,.002,abs(seam-.009)))*smoothstep(.0,.31,sin(p.y*1230.))*aa;
	float grain=field(grid*.39);
	float fleck=field(q*vec2(64.,119.));
	float roll=sin(37.*UV.y+2.65*sin(18.85*UV.x)+.29*fleck);
	float fold=roll*pow(abs(UV.y*2.-1.),1.65);
	float finish=.94+resolve*twill+.19*fold+.11*fleck+.08*field(q*19.);
	finish*=.49+.51*smoothstep(.0,.004,seam);
	float wear=exp(-abs(seam-.005)*334.)+.86*exp(-abs(UV.y-.045)*98.);
	vec3 cloth=mix(dye.rgb,vec3(dot(dye.rgb,vec3(.29,.64,.07))),boot?.12:.22);
	ALBEDO=cloth*(.81+.17*resolve*grain)*finish+.049*stitch+.019*wear;
	ALBEDO*=.67+.33*smoothstep(.01,.16,min(UV.y,1.-UV.y));
	ROUGHNESS=boot?.61+.19*grain:.793+.1*fleck;
	SPECULAR=boot?.24:.16;
	RIM=boot?.025:.093;
	RIM_TINT=.89;
	vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
	NORMAL=normalize(n+aa*vec3(fleck-.5,grain-.5,0.)*.11);
	if(jacket && p.z<-.05){
		float x=abs(p.x);
		float y=p.y;
		float welt=abs(y-1.067-.62*(x-.056));
		float tape=1.-smoothstep(.009,.012,x);
		float zip=(1.-smoothstep(.003,.0048,x))*smoothstep(.06,.71,sin(1260.*y+sign(p.x)*1.88));
		float pocket=(1.-smoothstep(.0042,.008,welt))*smoothstep(.048,.054,x)*(1.-smoothstep(.14,.147,x));
		float yoke=smoothstep(1.27,1.274,y+.14*x);
		ALBEDO*=1.-.29*yoke;
		ALBEDO=mix(ALBEDO,vec3(.009,.018,.019),max(pocket,tape));
		ALBEDO+=vec3(.18,.16,.124)*zip;
		ALBEDO+=vec3(.067,.052,.03)*aa*step(.0,sin(1166.*y))*(1.-smoothstep(.0006,.0017,abs(x-.014)));
		ROUGHNESS-=zip*.34;
	}
}
