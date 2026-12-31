shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float sun=1.;
uniform float wet=1.;
uniform float turbidity=0.;
uniform sampler2D masks : filter_linear, repeat_disable;
uniform sampler2D cells:filter_nearest,repeat_disable;
uniform vec4 pigments[6];
uniform int cuts=0;
uniform vec4 axes[8];
uniform vec4 settings[8];
uniform vec4 shades[8];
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
	vec3 tone=COLOR.rgb;
	float soil=UV.x;
	// Scatter grains either side of a rounded seam without moving the planting surface.
	if(cuts==0 && UV.y>.9){
		vec2 size=vec2(textureSize(cells,0));
		vec2 coord=(pos.xz/vec2(8.28,2.934)+.5)*size-.5;
		vec2 jitter=hash2(floor(pos.xz*54.))-.5;
		coord+=(vec2(mottling,sand(p.yx*4.9)-.5)*.24+jitter*.16);
		vec2 corner=floor(coord);
		vec2 u=fract(coord);
		float votes[6]=float[6](0.,0.,0.,0.,0.,0.);
		float key=0.;
		vec3 pigment=vec3(0.);
		float dark=0.;
		for(int j=0;j<4;j++){
			vec2 off=vec2(float(j%2),float(j/2));
			int id=int(texture(cells,(corner+off+.5)/size).r*255.+.5)-1;
			if(id>=0 && id<6){
				vec2 weight=1.-abs(off-u);
				float g=weight.x*weight.y;
				votes[id]+=g;
				if(votes[id]>key){
					key=votes[id];
					pigment=pigments[id].rgb;
					dark=id==5?1.:0.;
				}
			}
		}
		if(key>.0){
			tone=pigment;
			soil=dark;
		}
	}
	float cover=UV2.x<.5?1.:0.;
	for(int i=0;i<cuts;i++){
		if(float(i+1)<UV2.x-.5) continue;
		float side;
		if(settings[i].w>.5){
			vec2 uv=clamp(pos.xz/vec2(8.4,3.)+.5,vec2(.002),vec2(.998));
			side=.5+settings[i].y*(texture(masks,vec2(uv.x,(uv.y+float(i))/8.)).r-.5);
		}else{
		vec2 v=pos.xz-axes[i].xy, d=axes[i].zw;
		float u=clamp(dot(v,d)/dot(d,d),0.,1.);
		float gap=(dot(v,normalize(vec2(d.y,-d.x)))-4.*settings[i].x*u*(1.-u))*settings[i].y;
		float w=max(.009,fwidth(gap));
		side=smoothstep(-w,w,gap+.008*(grit-.5));
		}
		cover=max(cover,side);
		tone=mix(tone,shades[i].rgb*UV.y,side);
		soil=mix(soil,settings[i].z,side);
	}
	if(cover<.5) discard;
	vec3 base=tone*(.70+.26*grit+.22*mottling+.047*ridges);
	float speck=smoothstep(.85,.97,grit);
	// A jittered aggregate, sampled in the bed and front section.
	vec2 grain=(pos.xz+pos.y*vec2(.25,.94))*27.;
	grain+=vec2(mottling,sand(p*7.))*.93;
	float nearest=2.;
	float tint=.5;
	vec2 b=vec2(0.);
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 off=vec2(float(x),float(y));
			vec2 seed=hash2(floor(grain)+off);
			vec2 v=fract(grain)-off-.5-(seed-.5)*.84;
			float gap=length(v)*(.8+.44*seed.x);
			if(gap<nearest){nearest=gap; b=v; tint=seed.y;}
		}
	}
	float clarity=1.-smoothstep(.26,1.08,length(fwidth(grain)));
	float pellet=(1.-smoothstep(.24,.59,nearest))*(.52-.44*b.y)-.28;
	float chips=clarity*(.59*pellet+.35*(tint-.5));
	base*=1.+chips*.43+.28*(sand(p*48.)-.5);
	base=mix(base,tone*(.62+chips+.131*mottling+.073*grit),soil);
	ALBEDO=base+vec3(.13,.095,.055)*speck*(1.-soil);
	ROUGHNESS=mix(.92-.11*grit,.94,soil);
	SPECULAR=.22;
	vec2 q=p*vec2(1.62,2.45)+.14*vec2(sin(t+p.y*7.),cos(t*.7+p.x*6.));
	q+=.1*sin(3.2*q.yx+t*.73);
	float edge=focus(q,t);
	float crest=smoothstep(.53,.96,sand(p*2.5-t*.57));
	float pool=smoothstep(.21,.8,sand(p*1.7+t*.33));
	float thread=exp(-edge*17.)*(.19+.81*pool);
	float glint=pow(thread,3.);
	float power=(1.-.76*soil)*wet*sun*(1.-.8*turbidity)*smoothstep(.16,.26,pos.y);
	EMISSION=power*(base*.13+sqrt(base)*vec3(.58,.89,1.)*(thread*.62+glint*1.2+crest*thread*1.6));
}
