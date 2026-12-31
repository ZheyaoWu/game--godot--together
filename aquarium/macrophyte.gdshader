shader_type spatial;
render_mode cull_disabled;
uniform float activity=0.;
uniform float flow=.4;
instance uniform vec3 bed_x=vec3(0.);
instance uniform vec3 bed_z=vec3(0.);
varying vec3 origin;
varying float depth;
float limit_axis(float v,float extent){
	float edge=max(0.,abs(v)-extent+.13);
	return sign(v)*(min(abs(v),extent-.13)+.13*edge/(edge+.13));
}
void vertex(){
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
}
void fragment(){
	float across=abs(UV.x);
	float t=UV.y;
	float detail=1.-smoothstep(.022,.116,fwidth(t));
	float vein=abs(fract(t*8.4-across*(1.57-.57*t)+.23*across*across+.14*sin(15.*t+UV.x))-.5);
	float veinlets=(1.-smoothstep(.01,.047,vein))*detail*smoothstep(.04,.32,across)*(1.-smoothstep(.71,1.,across));
	float fiber=sin(56.*UV.x+sin(t*11.))*.038*(1.-smoothstep(.036,.12,fwidth(UV.x)));
	float margin=smoothstep(.87,1.,across);
	float mottling=.054*sin(dot(origin,vec3(29.,15.,-14.)))*cos(origin.y*48.+origin.z*8.);
	float facing=abs(dot(VIEW,NORMAL));
	float canopy=smoothstep(.02,1.83,origin.y);
	float shade=.78+.12*sin(origin.x*19.+origin.z*9.+origin.y*6.)+.1*cos(origin.z*24.+origin.y*17.);
	float tip=smoothstep(.04,.84,t);
	vec3 c=COLOR.rgb*mix(vec3(.57,.72,.68),vec3(1.08,1.,.86),canopy);
	c*=shade+.09*tip+fiber+mottling;
	c*=mix(vec3(.52,.67,.72),vec3(1.),depth);
	float blotch=sin(dot(origin,vec3(91.,46.,18.)))*sin(dot(origin,vec3(11.,29.,17.)));
	c*=1.+.12*blotch*detail;
	float rib=(1.-smoothstep(.014,.072,across))*step(.001,t);
	float edge=smoothstep(.34,1.,across);
	float width=1.-smoothstep(.14,.47,fwidth(UV.x));
	ALBEDO=c*(1.+.23*veinlets+.106*margin+.15*width*rib);
	BACKLIGHT=c*(.35+.19*edge);
	SPECULAR=.125;
	ROUGHNESS=.71-.08*veinlets;
	EMISSION=c*(.036+.046*pow(1.-facing,3.));
	// A few pinpoints of oxygen cling to the margins of illuminated leaves.
	float seed=fract(sin(dot(floor(origin.xz*3.+MODEL_MATRIX[3].xz),vec2(18.74,78.1)))*387.2);
	vec2 u=vec2((across-.823)*.41,fract(t*3.+seed)-.5);
	float d=length(u);
	float bead=(1.-smoothstep(.032,.058,d))*smoothstep(.37,.84,seed)*detail*activity;
	EMISSION+=vec3(.57,.89,.94)*bead*(1.6*exp(-2400.*dot(u+.017,u+.017))+.74*smoothstep(.016,.042,d));
}
