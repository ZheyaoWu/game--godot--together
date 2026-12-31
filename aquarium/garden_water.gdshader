shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform vec2 impact=vec2(100.);
uniform float day=1.;
varying vec2 p;
#include "shore_noise.gdshaderinc"
float pool(vec2 q,float t){
	float r=length(q-impact)*(1.+.029*sin(q.x*9.+sin(q.y*7.)+t*.83));
	float ring=sin(45.*r-t*8.+.45*sin(t*3.3-r*18.))+.28*cos(76.*r-t*13.);
	float w=sin(q.x*6.+q.y*9.+t*1.5+sin(q.x*3.-t))+.63*cos(q.y*14.-q.x*4.-t*1.2);
	return .0035*w+.0045*ring*exp(-r*2.42);
}
void vertex(){
	p=VERTEX.xz;
	VERTEX.y+=pool(p,TIME);
}
void fragment(){
	float h=pool(p,TIME);
	vec2 slope=(vec2(pool(p+vec2(.006,0.),TIME),pool(p+vec2(0.,.006),TIME))-h)/.006;
	slope+=.016*vec2(sin(p.y*37.+p.x*32.+TIME*3.),cos(p.x*44.-TIME*2.));
	vec3 n=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(-slope.x,1.,-slope.y));
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
	float r=length(p-impact);
	float froth=(1.-smoothstep(.018,.12,r))*(.43+.57*field(p*119.+TIME*12.));
	float sky=smoothstep(.1,.35,ray.y+.33*field(ray.xz*7.+p*.28)-.25);
	float gleam=pow(max(0.,dot(ray,normalize(vec3(-.3,.68,.71)))),180.);
	vec3 color=mix(vec3(.017,.058,.048),vec3(.24,.436,.51),sky);
	ALBEDO=(color+vec3(.6,.8,.87)*(froth+gleam))*mix(vec3(.12,.19,.35),vec3(1.),day);
	ALPHA=clamp(.086+.051*sky+.38*edge+.63*froth+.3*gleam+.28*length(slope),.08,.9);
}
