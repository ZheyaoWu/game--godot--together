shader_type spatial;
render_mode cull_disabled;
uniform float wind=0.;
uniform float side=1.;
varying float pleat;
void vertex(){
	float h=UV.y;
	float t=TIME*1.27+side*1.84-h*2.85;
	float flutter=sin(t+UV.x*2.)+.29*sin(1.73*t-UV.x*4.)+.12*cos(.51*t);
	float loose=h*h*wind;
	float phase=UV.x*43.+h*1.16+loose*.63*flutter;
	pleat=sin(phase);
	VERTEX.z+=pleat*.17+.061*sin(phase*2.)+.12*h+loose*(.53+.34*flutter);
	VERTEX.x+=loose*(.31*sin(t*1.21)+side*.15);
	VERTEX.y+=.065*pleat*h+loose*(.12+.1*flutter);
	NORMAL=normalize(vec3(-(.36*cos(phase)+.16*cos(2.*phase)),.15*loose,1.));
}
void fragment(){
	float seam=step(.976,UV.y)+1.-step(.014,min(UV.x,1.-UV.x));
	ALBEDO=vec3(1.,.872,.695)*(.87+.106*pleat+.018*sin(UV.x*359.));
	BACKLIGHT=vec3(.21,.172,.114);
	ALPHA=clamp(.69+.12*pleat+.15*seam,0.,.96);
	ROUGHNESS=.95;
}
