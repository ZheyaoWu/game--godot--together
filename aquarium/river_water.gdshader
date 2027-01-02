shader_type spatial;
render_mode unshaded,depth_draw_never;
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec3 water : source_color = vec3(.085,.45,.48);
uniform vec2 stain=vec2(0.);
uniform bool ripple=false;
varying vec3 p;
varying vec3 axis;
varying vec3 eye;
varying float level;
float n(vec2 q){
	return texture(field,q).r;
}
void vertex(){
	level=length(MODEL_MATRIX[1].xyz);
	p=VERTEX;
	axis=NORMAL;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	if(ripple){
		VERTEX.y+=.058*sin(p.z*2.+TIME)+.047*cos(p.x*2.3-TIME*1.24+p.z);
	}
}
void fragment(){
	vec2 q=p.xz*vec2(.024,.046);
	float t=TIME*.024;
	vec3 ray=normalize(p-eye);
	float f=pow(clamp(1.-abs(dot(ray,axis)),0.,1.),4.);
	if(ripple){
		// The underside has a flipped local Z. Both sides share one wave.
		q.y*=sign(MODEL_MATRIX[1].y);
		vec2 fold=vec2(sin(q.y*11.+t*14.),sin(q.x*17.-t*8.));
		vec2 uv=q*vec2(.82,.66)+.034*fold;
		float w=n(uv+vec2(t*.61,-t*.53))+.44*n(uv.yx*1.84+vec2(-.69*t,.61*t));
		float aa=min(.047,fwidth(w)*.66);
		float crest=1.-smoothstep(.002,.036+aa,abs(w-.737));
		float filament=1.-smoothstep(.001,.021+aa,abs(w-.808));
		float gold=smoothstep(.39,.66,n(q*.34+vec2(.14*t,0.)));
		vec3 sky=mix(water*.24,water*1.97,smoothstep(.46,.96,w));
		vec3 pearl=mix(vec3(.3,.91,.84),vec3(1.98,1.24,.28),gold);
		ALBEDO=sky+pearl*(.87*crest+filament*1.42);
		ALPHA=(eye.y>0.?.075:.275)+.14*f+.18*crest+.16*filament;
	}else{
		// Limit absorption to the shorter of the opaque scene and exit pane.
		float z=textureLod(depth_map,SCREEN_UV,0.).x;
		vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float dist=max(0.,length(scene.xyz)/max(.000001,scene.w)-length(VERTEX));
		// Transform the exit length back to world units when draining.
		vec3 sides=(vec3(17.,12.65,11.)-sign(ray)*p)/max(abs(ray),vec3(.00001));
		float stretch=length(ray*vec3(1.,level,1.));
		dist=clamp(min(dist,stretch*min(sides.x,min(sides.y,sides.z))),0.,41.);
		float h=clamp(.5+p.y/25.3,0.,1.);
		// Short, clear paths should leave fish pigment and wood almost intact.
		float pure=.004+.0037*dist+.073*smoothstep(11.,30.,dist);
		float waste=clamp(stain.y,0.,1.);
		float tannin=clamp(stain.x,0.,1.);
		float haze=1.-exp(-dist*(waste*.085+tannin*.042));
		float veil=1.-(1.-pure)*(1.-haze*.91);
		vec3 medium=mix(water*vec3(.43,.59,.53),vec3(.396,.185,.028),tannin);
		medium=mix(medium,vec3(.216,.209,.149),waste*.87);
		// Only the visible column scatters light. The wave is sampled in
		// tank space, so a passer-by sees the beam slide behind a branch.
		float shafts=0.;
		float spark=0.;
		// Project an equidistant ray step once. Preserve all ten integration
		// samples, including the same wave frequencies and mip levels.
		vec3 step_ray=ray*(dist/stretch*.1);
		float drop=(12.65-p.y-.5*step_ray.y)*level;
		vec2 spot0=p.xz+step_ray.xz*.5+vec2(.32,-.13)*drop;
		vec2 stride=step_ray.xz-vec2(.32,-.13)*step_ray.y*level;
		float decay=exp(-.081*drop);
		float ratio=exp(.081*step_ray.y*level);
		for(int i=0;i<10;i++){
			vec2 spot=spot0+stride*float(i);
			vec2 uv=spot*vec2(.013,.017);
			float a=textureLod(field,uv+vec2(t*.172,t*.114),2.8).r;
			float b=textureLod(field,uv.yx*.65-vec2(t*.21,.0),3.1).r;
			float fan=1.-smoothstep(.003,.065,abs(.66*a+.34*b-.553));
			float core=1.-smoothstep(.0,.019,abs(a-.517));
			vec2 d=spot-vec2(2.6,-1.9);
			float pool=exp(-dot(d,d)*.016)+.65*exp(-.037*dot(spot+vec2(10.,-5.),spot+vec2(10.,-5.)));
			float falloff=(.086+pool)*decay;
			decay*=ratio;
			shafts+=(fan+.37*core)*falloff;
			spark+=core*core*falloff;
		}
		float reach=(1.-exp(-dist*.105))*(1.-.63*waste);
		vec3 beam=mix(vec3(.22,.56,.47),vec3(.91,.54,.24),clamp(water.r*2.+tannin,0.,1.));
		vec3 light=(beam*shafts*.106+vec3(.73,.59,.25)*spark*.111)*reach;
		float rim=(1.-abs(axis.y))*(1.-smoothstep(.0,.068,12.65-p.y));
		float reflection=.025*f;
		float alpha=clamp(veil*(1.-.62*abs(axis.y))+reflection+.31*rim,.009,.96);
		// Decouple highlights from the amount of blue in the column.
		ALBEDO=medium*(.43+.57*h)+(light+vec3(.82,.97,.83)*(.22*rim+reflection))/alpha;
		ALPHA=alpha;
	}
}
