// Sparse surface features in world units. Fade subpixel marks into the base
// material, keeping seeds fixed while the camera pans.
vec3 plot_seed(vec2 k) {
	vec3 p=fract(k.xyx*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.xxy+p.yzz)*p.zyx);
}
float grit_layer(vec2 q) {
	float px=length(fwidth(q));
	vec2 k=floor(q);
	vec2 u=fract(q);
	u=u*u*(3.-2.*u);
	float v=mix(mix(plot_seed(k).x,plot_seed(k+vec2(1,0)).x,u.x),
		mix(plot_seed(k+vec2(0,1)).x,plot_seed(k+1.).x,u.x),u.y);
	return (v-.5)*(1.-smoothstep(.27,1.,px));
}
vec3 litter(vec3 base,vec2 q,float density,vec3 tint,bool leaves) {
	vec3 seed=plot_seed(floor(q));
	float aa=clamp(length(fwidth(q))*.62,.006,.4);
	vec2 u=fract(q)-.5-(seed.xy-.5)*.42;
	vec2 axis=normalize(seed.yz-vec2(.51,.49)+.0003);
	u=vec2(dot(axis,u),dot(vec2(-axis.y,axis.x),u));
	float len=.12+.13*seed.y;
	float t=abs(u.x)/len;
	float width=leaves?.081:.125;
	float rim=abs(u.y+.031*u.x*t)-width*(1.-(leaves?t*t:t*t*t));
	float shape=(1.-smoothstep(-aa,aa,rim))*(1.-smoothstep(.94,1.12,t));
	float vein=1.-smoothstep(.002,.007+aa,abs(u.y));
	float ao=1.-smoothstep(.015,.073+aa,rim);
	float mask=step(seed.x,density)*(1.-smoothstep(.037,.19,aa));
	vec3 pigment=tint*(.6+.68*seed.y+.26*clamp(u.y/width,-1.,1.)+.2*vein);
	return mix(base*(1.-.33*ao*mask),pigment,mask*shape*.81);
}
