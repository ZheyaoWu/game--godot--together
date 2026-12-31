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
	float p=UV.x*44.+.78*sin(UV.x*13.+side)+.18*sin(UV.x*27.);
	float phase=p+.64*h*sin(p*.36+h*2.1)+loose*.63*flutter;
	pleat=sin(phase);
	VERTEX.z+=pleat*(.18+.042*sin(p*.33+h))+.044*sin(phase*2.)+.12*h+loose*(.53+.34*flutter);
	VERTEX.x+=loose*(.31*sin(t*1.21)+side*.15);
	VERTEX.y+=.065*pleat*h+loose*(.12+.1*flutter);
	NORMAL=normalize(vec3(-(1.21*cos(phase)+.52*cos(2.*phase)),.15*loose,1.));
}
void fragment(){
	float seam=step(.978,UV.y)+1.-step(.016,min(UV.x,1.-UV.x));
	vec2 fiber=vec2(316.,1185.)*UV;
	float crosshatch=sin(fiber.x)*sin(fiber.y)*(1.-smoothstep(.45,3.,length(fwidth(fiber))));
	float shade=.79+.15*pleat+.04*sin(UV.x*117.)+.05*crosshatch;
	ALBEDO=vec3(1.,.9,.775)*shade*mix(.63,1.,smoothstep(0.,.1,UV.y));
	BACKLIGHT=vec3(.31,.28,.235);
	ALPHA=clamp(.54+.126*pleat+.16*seam+.055*crosshatch,.32,.94);
	ROUGHNESS=.95;
}
