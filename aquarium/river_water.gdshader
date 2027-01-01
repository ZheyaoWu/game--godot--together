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
	vec2 q=p.xz*vec2(.061,.113);
	float t=TIME*.024;
	vec3 ray=normalize(p-eye);
	float f=pow(1.-abs(dot(ray,axis)),4.);
	if(ripple){
		float w=n(q+vec2(t,-t*.7))+.42*n(q.yx*2.1+vec2(-1.4*t,t));
		float crest=smoothstep(.74,.963,w);
		ALBEDO=mix(water*.75,vec3(.46,.89,.92),crest)+vec3(.81,1.,1.)*smoothstep(.92,1.19,w)*.68;
		ALPHA=(eye.y>0.?.17:.4)+.23*f;
	}else{
		// Limit absorption to the shorter of the opaque scene and exit pane.
		float z=textureLod(depth_map,SCREEN_UV,0.).x;
		vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float dist=max(0.,length(scene.xyz)/max(.000001,scene.w)-length(VERTEX));
		vec3 sides=(sign(ray)*vec3(17.,12.65,11.)-p)/(ray+vec3(.000001));
		dist=clamp(min(dist,min(sides.x,min(sides.y,sides.z))),0.,41.);
		float h=clamp(.5+p.y/25.3,0.,1.);
		float absorb=1.-exp(-dist*(.061+.12*stain.y));
		float shafts=0.;
		for(int i=0;i<7;i++){
			vec3 s=p+ray*dist*(float(i)+.5)/7.;
			vec2 top=(s.xz+vec2(.19,.13)*(s.y-12.65))*.037;
			float a=textureLod(field,top+vec2(t*.36,t*.4),1.).r;
			float b=textureLod(field,top.yx+vec2(-t*.42,0.),1.).r;
			shafts+=smoothstep(.55,.78,a*.62+.38*b)*smoothstep(-13.,13.,s.y);
		}
		float rim=(1.-abs(axis.y))*(1.-smoothstep(.0,.11,12.65-p.y));
		float glow=.17+.66*h*h+.158*shafts;
		vec3 col=mix(mix(water,vec3(.34,.185,.035),stain.x),vec3(.225,.238,.185),stain.y*.8)*glow+vec3(.19,.25,.21)*shafts*.063;
		float reflection=smoothstep(.77,.83,abs(ray.x))*.041+.08*f;
		ALBEDO=col+vec3(.43,.64,.71)*reflection+vec3(.66,.94,.97)*rim;
		ALPHA=clamp((.018+.97*absorb+.16*f+reflection+.37*rim)*(1.-.56*abs(axis.y)),.05,.98);
	}
}
