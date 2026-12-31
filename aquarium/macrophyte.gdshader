shader_type spatial;
render_mode cull_disabled;
uniform float activity=0.;
uniform float flow=.4;
varying vec3 origin;
void vertex(){
	origin=VERTEX;
	float phase=MODEL_MATRIX[3].x*4.+MODEL_MATRIX[3].z*2.4;
	float t=TIME*(.98+.42*flow)-VERTEX.y*1.8+phase;
	float weight=smoothstep(.02,1.45,VERTEX.y)*(.025+.068*flow);
	VERTEX.x+=weight*(sin(t)+.35*cos(t*1.78+VERTEX.x*3.));
	VERTEX.z+=weight*.37*cos(t*1.2+VERTEX.z*4.);
}
void fragment(){
	float across=abs(UV.x);
	float t=UV.y;
	float detail=1.-smoothstep(.022,.116,fwidth(t));
	float vein=abs(fract(t*10.-across*.54)-.5);
	float veinlets=(1.-smoothstep(.01,.047,vein))*detail*smoothstep(.04,.32,across)*(1.-smoothstep(.71,1.,across));
	float fiber=sin(56.*UV.x+sin(t*11.))*.038*(1.-smoothstep(.036,.12,fwidth(UV.x)));
	float margin=smoothstep(.87,1.,across);
	float mottling=.054*sin(dot(origin,vec3(29.,15.,-14.)))*cos(origin.y*48.+origin.z*8.);
	float facing=abs(dot(VIEW,NORMAL));
	vec3 c=COLOR.rgb*(.69+.25*smoothstep(-.07,.76,origin.y)+fiber+mottling);
	ALBEDO=c*(1.+.38*veinlets+.19*margin);
	BACKLIGHT=c*.39;
	SPECULAR=.26;
	ROUGHNESS=.53-.1*veinlets;
	EMISSION=c*(.046+.19*pow(1.-facing,3.));
	// A few pinpoints of oxygen cling to the margins of illuminated leaves.
	float seed=fract(sin(dot(floor(origin.xz*3.+MODEL_MATRIX[3].xz),vec2(18.74,78.1)))*387.2);
	vec2 u=vec2((across-.823)*.41,fract(t*3.+seed)-.5);
	float d=length(u);
	float bead=(1.-smoothstep(.032,.058,d))*smoothstep(.37,.84,seed)*detail*activity;
	EMISSION+=vec3(.57,.89,.94)*bead*(1.6*exp(-2400.*dot(u+.017,u+.017))+.74*smoothstep(.016,.042,d));
}
