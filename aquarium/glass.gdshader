shader_type spatial;
render_mode depth_draw_never, cull_back, unshaded;
#include "ripple_field.gdshaderinc"
uniform vec3 pane_center;
uniform float thickness_mm=10.;
varying vec2 pane_uv;
varying float cut;
varying float tide_line;
varying vec4 left_image;
varying vec4 right_image;

// Intersect the sightline to the virtual light below the surface with this pane.
// The apparent lamp moves with the sampled surface height and local tilt.
vec4 project_led(vec3 eye,vec3 source,vec2 axis){
	float h=surface_height(source.xz,TIME);
	vec2 slope=(vec2(surface_height(source.xz+vec2(.06,0.),TIME),
		surface_height(source.xz+vec2(0.,.06),TIME))-h)/.06;
	vec3 normal=normalize(vec3(-slope.x,1.,-slope.y));
	vec3 image=source-2.*(source.y-water_y-h)*normal.y*normal;
	float depth=dot(pane_center.xz,axis);
	float from=dot(eye.xz,axis);
	float u=(from-depth)/max(.001,from-dot(image.xz,axis));
	vec3 hit=mix(eye,image,u);
	float strength=smoothstep(0.,.25,from-depth)*(1.-smoothstep(.96,1.,u));
	return vec4(dot(hit.xz,axis.yx),hit.y,clamp(u,.01,1.),strength);
}
void vertex(){
	vec2 axis=abs(pane_center.x)>0. ? vec2(sign(pane_center.x),0.) : vec2(0.,sign(pane_center.z));
	vec3 pos=VERTEX+pane_center;
	pane_uv=vec2(dot(pos.xz,axis.yx),pos.y);
	tide_line=pos.y-water_y;
	cut=1.-abs(dot(NORMAL.xz,axis));
	left_image=vec4(0.);
	right_image=vec4(0.);
	if(dot(lamp_rgb,lamp_rgb)>.001){
		vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz+pane_center;
		left_image=project_led(eye,led_start,axis);
		right_image=project_led(eye,led_end,axis);
	}
}
// Approximate a polished facet with three refractive indices. Exaggerate the
// tiny angular separation slightly to keep it visible at gameplay distances.
vec3 flare(vec4 anchor,float dir,float incidence){
	vec2 d=(pane_uv-anchor.xy)/max(.24,anchor.z);
	d.x*=dir;
	vec3 angles=asin(vec3(incidence)/vec3(1.514,1.519,1.531));
	vec3 offset=(angles-angles.g)*mix(5.,9.,thickness_mm/19.);
	float radius=length(d);
	float aa=clamp(fwidth(d.y)+.36*fwidth(d.x),.001,.046);
	vec3 bands=vec3(0.);
	for(int i=0;i<3;i++){
		float m=float(i);
		vec3 out_ray=abs(d.y+d.x*(.2+.28*m+offset*(1.+m*.5)));
		bands+=exp(-out_ray/(.006+.48*aa+.004*radius))*(1.-.28*m);
	}
	float taper=smoothstep(-.06,.06,d.x)*exp(-radius*1.85);
	return (bands*taper+exp(-radius*17.))*anchor.w;
}
void fragment(){
	float facing=clamp(dot(VIEW,NORMAL),0.,1.);
	float f=pow(1.-facing,4.);
	vec2 edge=min(UV,1.-UV);
	float rim=1.-smoothstep(.0,cut>.5 ? .087 : .003,min(edge.x,edge.y));
	vec2 px=edge/max(fwidth(UV),vec2(.00001));
	float line=1.-smoothstep(.2,1.14,min(px.x,px.y));
	float a=.012+.088*f+.19*rim+.41*line;
	vec3 tint=mix(vec3(.33,.74,.75),vec3(.76,.99,.98),line);
	if(cut>.5){
		a=.36+.26*f+.25*rim;
		tint=mix(vec3(.055,.36,.33),vec3(.68,1.,.97),.34+.56*rim);
	}
	vec3 energy=vec3(0.);
	if(left_image.w+right_image.w>.001 && cut<.5){
		float inc=sin(.65+.55*acos(facing));
		energy=(flare(left_image,-1.,inc)+flare(right_image,1.,inc))*lamp_rgb*(.84-.59*daylight);
	}
	float bevel=4.*cut*(1.-cut);
	vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float bright=smoothstep(.12,.77,reflected.y);
	float internal=pow(1.-facing,2.);
	tint=mix(tint,mix(vec3(.014,.103,.094),vec3(.91,1.,.98),bright),.79*bevel);
	a+=bevel*(.21+.14*bright);
	float film=exp(-abs(tide_line-.008)*115.)*step(.17,water_y)*(1.-cut);
	float side_glow=exp(-abs(reflected.x+.43)*59.)*internal;
	energy+=daylight*vec3(.82,.92,.97)*(.18*film+.21*side_glow+.11*bevel*bright);
	float peaks=max(energy.r,max(energy.g,energy.b));
	ALPHA=clamp(a+peaks,.001,.94);
	ALBEDO=(tint*a*(.34+.66*daylight)+energy)/ALPHA;
}
