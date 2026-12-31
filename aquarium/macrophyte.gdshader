shader_type spatial;
render_mode cull_disabled;
uniform float activity=0.;
uniform float flow=.4;
instance uniform vec3 bed_x=vec3(0.);
instance uniform vec3 bed_z=vec3(0.);
varying vec3 origin;
varying vec3 water_pos;
varying float depth;
float limit_axis(float v,float extent){
	float edge=max(0.,abs(v)-extent+.13);
	return sign(v)*(min(abs(v),extent-.13)+.13*edge/(edge+.13));
}
void vertex(){
	if(UV.x>2.){
		float growth=smoothstep(UV.y-.16,UV.y,activity);
		VERTEX-=NORMAL*((UV.x-3.)/64.)*(1.-growth);
	}
	origin=VERTEX;
	float phase=MODEL_MATRIX[3].x*4.+MODEL_MATRIX[3].z*2.4;
	float t=TIME*(.98+.42*flow)-VERTEX.y*1.8+phase;
	float height=smoothstep(.02,1.45,VERTEX.y);
	float weight=height*(.025+.068*flow);
	// Coherent, location-dependent bend shared by branch and leaf vertices.
	VERTEX.x+=height*(.114*sin(phase+VERTEX.y*1.17)+.063*cos(phase*.7+VERTEX.y*2.1));
	VERTEX.z+=height*.116*sin(phase*.86+VERTEX.y*1.38);
	VERTEX.x+=weight*(sin(t)+.35*cos(t*1.78+VERTEX.x*3.));
	VERTEX.z+=weight*.37*cos(t*1.2+VERTEX.z*4.);
	float scale2=dot(bed_x.xy,bed_x.xy);
	depth=.5;
	if(scale2>.0000001){
		vec3 at=vec3(VERTEX.xz,1.);
		vec2 p=vec2(dot(at,bed_x),dot(at,bed_z));
		vec2 delta=vec2(limit_axis(p.x,4.124),limit_axis(p.y,1.448))-p;
		VERTEX.xz+=(bed_x.xy*delta.x+bed_z.xy*delta.y)/scale2;
		depth=smoothstep(-1.46,.51,p.y);
	}
	water_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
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

void fragment(){
	float facing=min(1.,abs(dot(VIEW,NORMAL)));
	float across=abs(UV.x);
	float t=UV.y;
	float edge=smoothstep(.45,1.,across);
	float detail=1.-smoothstep(.014,.087,fwidth(t));
	float resolved=1.-smoothstep(.12,.5,fwidth(UV.x));
	float canopy=smoothstep(.02,1.83,origin.y);
	vec2 u=vec2(UV.x,t*2.8)+origin.xy*1.7;
	float cells=grain(u*14.)-.5;
	float stain=grain(u*4.2)-.5;
	float line=t*8.7-across*(1.79-.83*t)+.43*across*across+.13*sin(17.*t+UV.x)+.043*cells;
	float side=1.-smoothstep(.008,.062,abs(fract(line)-.5));
	float veins=side*detail*smoothstep(.016,.27,across)*(1.-smoothstep(.71,.98,across));
	float rib=(1.-smoothstep(.008,.064-.035*t,across))*resolved*step(.001,t);
	float fiber=sin(65.*UV.x+sin(13.*t)+2.*cells)*.033*resolved;
	vec2 pos=water_pos.xz+vec2(.31,.17)*water_pos.y;
	float dapple=grain(pos*2.25+vec2(TIME*.086,-TIME*.037));
	float glint=1.-smoothstep(.005,.086,abs(grain(pos*5.+dapple+TIME*.072)-.56));
	float shade=.66+.13*sin(origin.x*19.+origin.z*9.+origin.y*6.)+.1*cos(origin.z*24.+origin.y*17.);
	vec3 c=COLOR.rgb*mix(vec3(.53,.66,.67),vec3(1.07,1.,.87),canopy);
	c*=mix(vec3(.48,.65,.71),vec3(1.),depth);
	c*=shade+.31*dapple+.10*glint*canopy+.085*t+fiber+.19*stain+.15*cells*detail;
	ALBEDO=c*(1.+.26*veins+.123*edge+.31*rib);
	BACKLIGHT=c*(.29+.29*edge);
	SPECULAR=.12;
	ROUGHNESS=.72-.07*veins;
	EMISSION=c*(.022+.054*pow(1.-facing,3.));
	if(UV.x>2.){
		vec3 n=dot(VIEW,NORMAL)<0.?-NORMAL:NORMAL;
		float rim=pow(1.-facing,2.);
		float strip=smoothstep(.93,.997,dot(n,normalize(vec3(-.31,.52,.78))));
		float bounce=smoothstep(.89,1.,dot(n,normalize(vec3(.24,-.76,.59))));
		ALBEDO=vec3(.021,.067,.038);
		EMISSION=vec3(.67,.87,.98)*(.04+.53*rim+1.94*strip+.69*bounce)*activity;
		SPECULAR=.62;
		ROUGHNESS=.21;
		BACKLIGHT=vec3(0.);
	}
}
