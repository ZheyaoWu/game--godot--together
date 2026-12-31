shader_type spatial;
render_mode cull_disabled;
#include "littoral.gdshaderinc"
varying vec3 p;
varying vec3 loc;
uniform bool specimen=false;
void vertex(){
	loc=VERTEX;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=loc.xz+loc.y*vec2(.61,-.36);
	float phase=specimen?3.1:COLOR.r*81.;
	uv+=vec2(phase);
	float grit=field(uv*126.);
	float bed=field(uv*4.1)+.36*field(uv*12.)+.23*field(uv*33.);
	float mineral=field(uv*58.+bed*3.);
	float band=loc.y+loc.z*.48+loc.x*.22+.12*(bed-.79);
	float quartz=1.-smoothstep(.008,.036,abs(band-.088));
	float cuts=1.-smoothstep(.005,.029,abs(fract(band*3.26+.27*bed)-.5));
	float h=bed*.016+mineral*.002+grit*.00056-.0017*cuts;
	vec3 rock=specimen?vec3(.37,.19,.079):COLOR.rgb;
	rock=rock*(.41+.56*bed+.29*mineral+.14*grit);
	rock=mix(rock,vec3(.81,.74,.62),quartz*(specimen?.79:.17)+.12*cuts+.37*smoothstep(.82,.95,mineral));
	rock*=.44+.56*smoothstep(-.031,.26,loc.y);
	float wet=1.-smoothstep(-53.79,-53.08,p.y-.21*bed);
	ALBEDO=rock*(1.-.47*wet);
	ROUGHNESS=.79-.55*wet+.095*(grit-.5);
	SPECULAR=.24+.21*wet;
	NORMAL=crag_normal(faceforward(NORMAL,-VIEW,NORMAL),VERTEX,h*clamp(length(fwidth(VERTEX))/max(.0001,length(fwidth(uv))),.05,1.6));
}
