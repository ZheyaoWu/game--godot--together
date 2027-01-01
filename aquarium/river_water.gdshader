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
float n(vec2 q){
	return texture(field,q).r;
}
void vertex(){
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
		float w=n(q+vec2(t,-t*.7))+.42*n(q.yx*2.1+vec2(-1.4*t,t));
		float crest=1.-smoothstep(.014,.052+min(fwidth(w),.08),abs(w-.706));
		float filigree=1.-smoothstep(.005,.026+min(fwidth(w),.07),abs(w-.786));
		vec3 sky=mix(water*.19,water*1.59,smoothstep(.46,.98,w));
		ALBEDO=sky+vec3(.25,.78,.76)*crest+vec3(1.72,1.17,.39)*filigree;
		ALPHA=(eye.y>0.?.24:.53)+.18*f;
	}else{
		// Limit absorption to the shorter of the opaque scene and exit pane.
		float z=textureLod(depth_map,SCREEN_UV,0.).x;
		vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float dist=max(0.,length(scene.xyz)/max(.000001,scene.w)-length(VERTEX));
		// Parallel rays have an unbounded exit, including on the optical axis.
		vec3 sides=(vec3(17.,12.65,11.)-sign(ray)*p)/max(abs(ray),vec3(.00001));
		dist=clamp(min(dist,min(sides.x,min(sides.y,sides.z))),0.,41.);
		float h=clamp(.5+p.y/25.3,0.,1.);
		float absorb=1.-exp(-dist*(.098+.091*stain.y));
		// Integrate a sloped, surface-anchored light field through the visible
		// interval only. Mip filtering keeps the rays soft at grazing angles.
		float shafts=0.;
		for(int i=0;i<9;i++){
			vec3 s=p+ray*dist*(float(i)+.5)/9.;
			vec2 top=(s.xz+vec2(.32,-.17)*(s.y-12.65))*vec2(.025,.019);
			float a=textureLod(field,top+vec2(t*.21,t*.13),2.).r;
			float b=textureLod(field,top.yx*.74-vec2(t*.27,0.),2.).r;
			float beam=1.-smoothstep(.003,.071,abs(.71*a+.29*b-.589));
			// Broad pools under the strips break the rays into drifting fans.
			float focus=.5+.5*cos(.48*s.x+.155*s.y-.38*s.z+.5*sin(TIME*.42));
			beam*=.13+1.43*focus*focus;
			shafts+=beam*smoothstep(-11.,14.,s.y)/9.;
		}
		float rim=(1.-abs(axis.y))*(1.-smoothstep(.0,.087,12.65-p.y));
		float glow=.095+.41*h*h+1.23*shafts;
		float soft=pow(max(.0,shafts),1.85);
		vec3 col=mix(mix(water,vec3(.34,.185,.035),stain.x),vec3(.225,.238,.185),stain.y*.8)*glow;
		col+=vec3(.009,.129,.142)*shafts+vec3(.66,.57,.18)*soft;
		float reflection=.005+.072*f;
		ALBEDO=col+vec3(.25,.58,.58)*reflection+vec3(.66,.94,.97)*rim;
		ALPHA=clamp((.012+.58*absorb+.49*smoothstep(13.,26.,dist)+.13*f+reflection+.37*rim)*(1.-.65*abs(axis.y)),.022,.975);
	}
}
