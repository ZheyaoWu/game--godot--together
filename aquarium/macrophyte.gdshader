shader_type spatial;
render_mode cull_disabled;
uniform float activity=0.;
uniform float flow=.4;
instance uniform vec3 bed_x=vec3(0.);
instance uniform vec3 bed_z=vec3(0.);
instance uniform vec2 bed_y=vec2(0.);
uniform sampler2D coverage : filter_linear,repeat_disable,hint_default_black;
varying vec3 bed;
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
	bed=vec3(0.);
	if(scale2>.0000001){
		vec3 at=vec3(VERTEX.xz,1.);
		vec2 p=vec2(dot(at,bed_x),dot(at,bed_z));
		vec2 delta=vec2(limit_axis(p.x,4.124),limit_axis(p.y,1.448))-p;
		VERTEX.xz+=(bed_x.xy*delta.x+bed_z.xy*delta.y)/scale2;
		bed=vec3((p+delta)/vec2(8.28,2.96)+.5,VERTEX.y*bed_y.x+bed_y.y);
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
	float line=t*(COLOR.a<.84?5.3:8.7)-across*(1.79-.83*t)+.43*across*across+.13*sin(17.*t+UV.x)+.043*cells;
	float side=1.-smoothstep(.008,.062,abs(fract(line)-.5));
	float veins=side*detail*smoothstep(.016,.27,across)*(1.-smoothstep(.71,.98,across));
	float rib=(1.-smoothstep(.008,.064-.035*t,across))*resolved*step(.001,t);
	float fiber=sin(56.*UV.x+sin(13.*t)+2.*cells)*.049*resolved;
	float tertiary=1.-smoothstep(.004,.042,abs(fract(16.*across+.39*sin(5.1*line)+.28*stain)-.5));
	if(COLOR.a<.63){
		veins=(1.-smoothstep(.01,.12,abs(fract(4.1*across+.06*stain)-.5)))*resolved;
		rib*=.5;
	}
	float pore=grain(u*67.+15.*stain);
	float fleck=smoothstep(.74,.94,pore)*smoothstep(.14,.46,stain)*detail*resolved;
	float dye=1.+detail*(.18*(pore-.5)+.13*tertiary*resolved);
	vec4 layers=texture(coverage,bed.xy);
	vec4 weights=max(vec4(0.),1.-abs(vec4(0.,1.,2.,3.)-bed.z));
	float shadow=dot(layers,weights)*step(.00001,bed_y.x);
	vec2 pos=water_pos.xz+vec2(.31,.17)*water_pos.y;
	float dapple=grain(pos*2.25+vec2(TIME*.068,-TIME*.027));
	float glint=1.-smoothstep(.005,.086,abs(grain(pos*5.+dapple+TIME*.072)-.56));
	float shade=.53+.19*grain(pos*3.+origin.y)+.16*grain(pos*6.3+origin.x*.51);
	float light=smoothstep(.27,.73,dapple+.14*stain);
	float water=1.-smoothstep(.038,.14,abs(grain(pos*3.7-dapple-TIME*.048)-.57));
	vec3 c=COLOR.rgb*mix(vec3(.53,.66,.67),vec3(1.07,1.,.87),canopy);
	c*=mix(vec3(.48,.65,.71),vec3(1.),depth);
	c*=shade+.42*light+.19*glint*canopy+.09*t+fiber+.24*stain+.16*cells*detail;
	c*=mix(vec3(1.),vec3(.32,.49,.48),shadow);
	c*=dye*(1.-.53*fleck);
	c*=1.+.15*water*light;
	ALBEDO=c*(1.+.36*veins+.135*edge+.41*rib);
	BACKLIGHT=c*(.34+.42*edge+.12*light);
	SPECULAR=.083+.089*edge;
	ROUGHNESS=.79-.11*veins-.081*stain;
	EMISSION=c*(.013+.046*pow(1.-facing,3.));
	if(UV.x>2.){
		vec3 n=dot(VIEW,NORMAL)<0.?-NORMAL:NORMAL;
		float rim=pow(1.-facing,2.);
		float strip=smoothstep(.93,.997,dot(n,normalize(vec3(-.31,.52,.78))));
		float bounce=smoothstep(.89,1.,dot(n,normalize(vec3(.24,-.76,.59))));
		ALBEDO=vec3(.018,.047,.031)*(.22+.78*facing);
		EMISSION=vec3(.67,.87,.98)*(.012+.62*rim+2.06*strip+.56*bounce)*activity;
		SPECULAR=.62;
		ROUGHNESS=.21;
		BACKLIGHT=vec3(0.);
	}
}
