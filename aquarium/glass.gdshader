shader_type spatial;
render_mode depth_draw_never, cull_back, unshaded;
#include "ripple_field.gdshaderinc"
uniform vec3 pane_center;
uniform float thickness_mm=10.;
varying vec3 local_pos;
varying float edge_weight;

void vertex(){
	vec2 axis=abs(pane_center.x)>0. ? vec2(sign(pane_center.x),0.) : vec2(0.,sign(pane_center.z));
	local_pos=VERTEX+pane_center;
	edge_weight=1.-abs(dot(NORMAL.xz,axis));
}

// Energy from the nearest point of the strip. Distances are in metres, even
// on tanks with different aspect ratios and rotated furniture.
float strip_light(vec3 p){
	vec3 scale_m=basin/vec3(8.32,3.9,2.96);
	vec3 ray=(led_start-p)*scale_m;
	vec3 span=(led_end-led_start)*scale_m;
	float t=clamp(-dot(ray,span)/max(dot(span,span),.0000001),0.,1.);
	ray+=span*t;
	float spread=.038+.31*basin.z;
	return spread*spread/(spread*spread+dot(ray,ray));
}
void fragment(){
	// MSAA can evaluate a subpixel bevel outside the covered triangle.
	// Extrapolated weights make both opacity and radiance go negative.
	float cut=clamp(edge_weight,0.,1.);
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
	float bevel=4.*cut*(1.-cut);
	vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float bright=smoothstep(.12,.77,reflected.y);
	float internal=pow(1.-facing,2.);
	tint=mix(tint,mix(vec3(.014,.103,.094),vec3(.91,1.,.98),bright),.79*bevel);
	a+=bevel*(.21+.14*bright);
	// Refraction is nearly achromatic through a parallel pane. Confine
	// the small spectral shift to the polished cut and the curved meniscus.
	float delta=local_pos.y-water_y;
	float pixel=max(.0001,fwidth(local_pos.y));
	float width=.005+.54*pixel;
	float lamp=strip_light(local_pos);
	vec3 led=lamp_rgb*lamp*(.68-.27*daylight);
	vec3 sky=daylight*vec3(.82,.92,.97);
	float film=0.;
	if(water_y>.17 && abs(delta)<.24+4.*width){
		vec2 point=clamp(local_pos.xz,vec2(-4.16,-1.48),vec2(4.16,1.48));
		float d=(delta-.006-surface_height(point,TIME))/width;
		film=exp(-d*d)*min(1.,.012/width)*(1.-cut);
	}
	vec3 eta=vec3(1.514,1.519,1.531);
	vec3 fresnel=(eta-1.)/(eta+1.);
	fresnel*=fresnel;
	fresnel+=f*(1.-fresnel);
	float polish=(.38+.62*bright)*bevel+.22*line+.13*rim;
	energy+=(led+.52*sky)*polish*(.16+fresnel)*mix(.81,1.12,clamp(thickness_mm/19.,0.,1.));
	energy+=(led+.47*sky)*film*(.14+.24*internal);
	float side_glow=exp(-abs(reflected.x+.43)*59.)*internal;
	energy+=sky*(.16*side_glow+.06*bevel*bright);
	float peaks=max(energy.r,max(energy.g,energy.b));
	ALPHA=clamp(a+peaks,.001,.94);
	ALBEDO=clamp((tint*a*(.34+.66*daylight)+energy)/ALPHA,vec3(0.),vec3(3.));
}
