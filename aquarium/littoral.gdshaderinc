#include "shore_noise.gdshaderinc"

// Shared bedding direction across the hillside and the loose fragments.
// Skew the samples by height so the grain also resolves on vertical faces.
vec3 weather(vec3 rock_pos, float incline, float unit, out float relief){
	vec3 v=rock_pos*unit;
	vec2 q=vec2(v.x+.37*v.z+.23*v.y,v.y+.46*v.z-.16*v.x);
	vec2 u=vec2(v.z-.25*v.x-.35*v.y,v.y+.34*v.x+.17*v.z);
	float body=field(q*.58)+.48*field(u*1.52)+.26*field(q*3.93);
	float fleck=field(u*8.4)+.39*field(q*15.1);
	float width=max(length(fwidth(q)),length(fwidth(u)));
	float detail=1.-smoothstep(.033,.11,width);
	float pore=(field(q*39.+u*11.)-.5)*detail;
	float warp=field(q*.31-u*.18)+.56*field(u*.58)+.32*field(q*2.74);
	float tilt=v.y+.24*v.x-.17*v.z+.75*body+.121*fleck+1.6*warp;
	float beds=abs(fract(tilt*.93)-.5);
	float cut=(1.-smoothstep(.009,.047+.19*width,beds))*smoothstep(.41,.83,field(q*.87+u*.61));
	float joint=abs(fract(.51*v.x+.31*v.z+.079*v.y+.42*body+.083*fleck+1.24*warp)-.5);
	float split=(1.-smoothstep(.004,.043+.16*width,joint))*smoothstep(.36,.79,field(u*.77));
	float hair=abs(fract(tilt*5.+fleck*.31)-.5);
	float vein=detail*(1.-smoothstep(.009,.043,hair))*smoothstep(.41,.83,field(q*2.9));
	float iron=field(q*1.1+field(u*3.));
	vec3 stone=mix(vec3(.046,.054,.056),vec3(.218,.184,.143),smoothstep(.38,1.25,body));
	stone=mix(stone,vec3(.204,.114,.065),.31*smoothstep(.49,.89,iron));
	float crack=max(cut*.64,split*.79);
	stone*=.56+.61*warp;
	stone*=.89+.29*(fleck-.4)+.32*pore-.54*crack+.43*vein;
	float patch=field(q*.84+u*.44)+.42*fleck+.24*pore;
	float moss=smoothstep(.88,1.23,patch)*smoothstep(-.02,.66,incline);
	stone=mix(stone,vec3(.148,.155,.061)*(.76+.35*fleck),moss*.67);
	relief=.117*body+.031*fleck-.018*crack+.003*pore+.003*vein;
	return stone;
}

// Surface gradient in the camera frame. No UV seams on broken edges.
vec3 crag_normal(vec3 n, vec3 pos, float height){
	vec3 a=dFdx(pos), b=dFdy(pos);
	vec3 dx=cross(b,n), dy=cross(n,a);
	float det=dot(a,dx);
	vec3 g=sign(det)*(dx*dFdx(height)+dy*dFdy(height))/max(abs(det),1.e-8);
	return normalize(n-clamp(g,vec3(-.49),vec3(.49)));
}
