shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
uniform float age=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float mist(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float t=max(0.,age-.5);
	vec2 p=UV-vec2(.5,0.);
	float wave=mist(p*5.-vec2(.12,.4)*t)+.45*mist(p*13.+vec2(.3,-.6)*t);
	p.x+=sin(10.*p.y-t)*.035+(.65-wave)*.17;
	float head=min(.84,t*.19);
	float a=0.;
	for(int i=0;i<7;i++){
		float k=float(i);
		vec2 q=p-vec2(.12*sin(2.4*k+t)*head,head*(1.-.135*k));
		float r=length(q);
		float curl=sin(atan(q.y,q.x+.00001)*2.+r*30.-t*2.+k);
		float radius=.012+min(.35,t*.034)*(1.+.25*curl+.45*wave);
		a+=exp(-r*r/(radius*radius))*.46;
	}
	float veil=0.;
	for(int i=0;i<4;i++){
		float u=float(i);
		float width=.008+.03*head+.016*t;
		float trail=p.x+.09*head*sin(15.*p.y+u*1.8-t*.8)+.06*(wave-.7);
		veil+=exp(-trail*trail/(width*width))*(1.-smoothstep(head*.68,head+.06,p.y))*.25;
	}
	float ink=(.34*min(a,1.)+.54*veil)*(.38+.65*wave);
	ink*=smoothstep(0.,.18,t)*(1.-smoothstep(3.,13.,t));
	ALBEDO=mix(vec3(.06,.47,.96),vec3(.028,.075,.56),min(ink*2.,1.));
	ALPHA=min(.46,ink);
}
