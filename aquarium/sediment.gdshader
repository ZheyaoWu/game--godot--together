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
varying vec3 pos;
#include "res://alluvium.gdshaderinc"
uniform float millimeters=48.;
uniform bool live=false;
varying flat int face_axis;
float sand(vec2 p){return silt(p);}
float focus(vec2 p,float t){
	vec2 i=floor(p), f=fract(p);
	vec2 d=vec2(8.);
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 cell=vec2(float(x),float(y));
			vec2 offset=cell+.5+.4*sin(t+sediment_hash(i+cell)*6.283)-f;
			float v=dot(offset,offset);
			d=vec2(min(d.x,v),min(d.y,max(v,d.x)));
		}
	}
	return sqrt(d.y)-sqrt(d.x);
}
float sample_level(vec2 ij,vec2 last){
	return texelFetch(cells,ivec2(clamp(ij,vec2(0.),last)),0).g*3.;
}
void vertex(){
	if(live){
		vec2 size=vec2(textureSize(cells,0));
		vec2 f=(VERTEX.xz/vec2(8.28,2.934)+.5)*size-.5;
		vec2 i=floor(f);
		vec2 a=fract(f);
		float h0=sample_level(i,size-1.);
		float h1=sample_level(i+vec2(1.,0.),size-1.);
		float h2=sample_level(i+vec2(0.,1.),size-1.);
		float h3=sample_level(i+1.,size-1.);
		VERTEX.y=mix(mix(h0,h1,a.x),mix(h2,h3,a.x),a.y);
		NORMAL=normalize(vec3(-mix(h1-h0,h3-h2,a.y)*size.x/8.28,1.,-mix(h2-h0,h3-h1,a.x)*size.y/2.934));
	}
	face_axis=live||UV.y>.9?0:(abs(NORMAL.x)>abs(NORMAL.z)?1:2);
	pos=VERTEX;
}
void fragment(){
	vec2 p=face_axis==0?pos.xz:(face_axis==1?pos.zy:pos.xy);
	vec2 mm=p*millimeters;
	float side_light=live?1.:UV.y;
	float origin=UV2.x;
	int kind=int(UV.x+.5);
	if(live){
		vec3 data=texture(cells,pos.xz/vec2(8.28,2.934)+.5).rgb;
		kind=int(data.r*255.+.5)-1;
		if(kind<0) discard;
		origin=round(data.b*255.);
	}
	float t=TIME*.52;
	float grit=sand(p*97.);
	float mottling=sand(p*4.)-.5;
	// Scatter grains either side of a rounded seam without moving the planting surface.
	if(cuts==0 && face_axis==0){
		vec2 size=vec2(textureSize(cells,0));
		vec2 coord=(pos.xz/vec2(8.28,2.934)+.5)*size-.5;
		vec2 jitter=sediment_hash(floor(pos.xz*millimeters*.63))-.5;
		coord+=(vec2(mottling,sand(p.yx*4.9)-.5)*.24+jitter*.16);
		vec2 corner=floor(coord);
		vec2 u=fract(coord);
		float votes[6]=float[6](0.,0.,0.,0.,0.,0.);
		float key=0.;
		for(int j=0;j<4;j++){
			vec2 off=vec2(float(j%2),float(j/2));
			int id=int(texture(cells,(corner+off+.5)/size).r*255.+.5)-1;
			if(id>=0 && id<6){
				vec2 weight=1.-abs(off-u);
				float g=weight.x*weight.y;
				votes[id]+=g;
				if(votes[id]>key){
					key=votes[id];
					kind=id;
				}
			}
		}
	}
	float cover=origin<.5?1.:0.;
	for(int i=0;i<cuts;i++){
		if(float(i+1)<origin-.5) continue;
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
		if(side>.5) kind=int(settings[i].z+.5);
	}
	if(cover<.5) discard;
	float soil=float(kind==5);
	float matte;
	vec4 sample_bed=sediment(mm,kind,pigments[kind].rgb,matte);
	vec3 base=sample_bed.rgb*side_light;
	NORMAL=grain_normal(VERTEX,NORMAL,sample_bed.w/millimeters);
	ALBEDO=base;
	ROUGHNESS=matte;
	SPECULAR=.29-.12*soil;
	EMISSION=base*(.064+.22*soil+.10*float(kind==3));
	vec2 q=p*vec2(1.62,2.45)+.14*vec2(sin(t+p.y*7.),cos(t*.7+p.x*6.));
	q+=.1*sin(3.2*q.yx+t*.73);
	float edge=focus(q,t);
	float crest=smoothstep(.53,.96,sand(p*2.5-t*.57));
	float pool=smoothstep(.21,.8,sand(p*1.7+t*.33));
	float thread=exp(-edge*17.)*(.19+.81*pool);
	float glint=pow(thread,3.);
	float power=(1.-.76*soil)*wet*sun*(1.-.8*turbidity)*smoothstep(.16,.26,pos.y);
	EMISSION+=power*(base*.13+sqrt(base)*vec3(.58,.89,1.)*(thread*.62+glint*1.2+crest*thread*1.6));
}
