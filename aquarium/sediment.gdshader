shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float sun=1.;
uniform float wet=1.;
uniform float turbidity=0.;
varying vec3 pos;
vec2 hash2(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.xx+h.yz)*h.zy);
}
float sand(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i).x,hash2(i+vec2(1,0)).x,f.x),mix(hash2(i+vec2(0,1)).x,hash2(i+1.).x,f.x),f.y);
}
float focus(vec2 p,float t){
	vec2 i=floor(p), f=fract(p);
	vec2 d=vec2(8.);
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 cell=vec2(float(x),float(y));
			vec2 offset=cell+.5+.4*sin(t+hash2(i+cell)*6.283)-f;
			float v=dot(offset,offset);
			d=vec2(min(d.x,v),min(d.y,max(v,d.x)));
		}
	}
	return sqrt(d.y)-sqrt(d.x);
}
void vertex(){ pos=VERTEX; }
void fragment(){
	vec2 p=pos.xz+vec2(.36,.18)*pos.y;
	float t=TIME*.52;
	float grit=mix(sand(p*158.),.5,smoothstep(.45,1.5,length(fwidth(p))*158.));
	float mottling=sand(p*4.)-.5;
	float ridges=sin(29.*p.y+3.*sin(p.x*2.6)+mottling*4.);
	vec3 base=COLOR.rgb*(.70+.26*grit+.22*mottling+.047*ridges);
	float speck=smoothstep(.85,.97,grit);
	ALBEDO=base+vec3(.13,.095,.055)*speck;
	ROUGHNESS=.74-.32*grit;
	SPECULAR=.22;
	vec2 q=p*vec2(1.62,2.45)+.14*vec2(sin(t+p.y*7.),cos(t*.7+p.x*6.));
	q+=.1*sin(3.2*q.yx+t*.73);
	float edge=focus(q,t);
	float crest=smoothstep(.53,.96,sand(p*2.5-t*.57));
	float pool=smoothstep(.21,.8,sand(p*1.7+t*.33));
	float thread=exp(-edge*17.)*(.19+.81*pool);
	float glint=pow(thread,3.);
	float power=wet*sun*(1.-.8*turbidity)*smoothstep(.16,.26,pos.y);
	EMISSION=power*(base*.13+sqrt(base)*vec3(.58,.89,1.)*(thread*.62+glint*1.2+crest*thread*1.6));
}