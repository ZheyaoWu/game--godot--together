shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float lift;
uniform float clock_s;
uniform vec2 drift;
uniform int mode;
varying float energy;
void vertex(){
	float seed=INSTANCE_CUSTOM.x;
	float angle=INSTANCE_CUSTOM.y*6.283185;
	float size=INSTANCE_CUSTOM.z;
	float phase=INSTANCE_CUSTOM.w;
	float speed=.158+.17*size+.038*seed;
	float t=fract(phase+clock_s*speed);
	float y=lift*t;
	vec2 axis=vec2(cos(angle),sin(angle));
	float radius=.0036+.008*size*size;
	vec2 q=axis*sqrt(seed)*.138;
	energy=smoothstep(0.,.024,t)*(1.-smoothstep(.81,1.,t));
	if(mode==1){
		q=axis*.089*sqrt(seed);
		radius*=.73;
		y=lift*fract(phase+clock_s*speed*.86);
		energy=smoothstep(0.,.018,y)*(1.-smoothstep(.82,1.,y/lift));
	}else if(mode==2){
		t=fract(phase+clock_s*.39);
		y=t*lift;
		float a=t*37.69911;
		q=.109*vec2(cos(a),sin(a));
		radius=.025;
		energy=.94;
	}else if(mode==3){
		t=fract(phase+clock_s*.85);
		y=lift*t;
		radius=.046;
		q=vec2(0.);
		energy=.99;
	}
	if(mode<2){
		vec2 flow=vec2(sin(y*6.-clock_s*1.55),cos(y*4.-clock_s*1.18));
		q+=(flow*.064+drift*t+.035*vec2(sin(y*13.-clock_s*2.3+angle),cos(y*7.+angle)))*t;
		q+=axis*seed*t*(mode==1?.32:.21);
		radius*=1.-.38*t;
	}
	vec3 origin=vec3(q.x,y,q.y);
	// Keep a soft one-pixel glint at normal tank viewing distance.
	vec4 center=MODELVIEW_MATRIX*vec4(origin,1.);
	float px=max(.0001,-center.z/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]));
	float visible_size=max(radius,px*1.45);
	energy*=min(1.,1.8*radius/visible_size);
	center.xy+=VERTEX.xy*visible_size*2.*vec2(1.,mode>=2?.88:1.);
	POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	if(d>1.) discard;
	float shell=smoothstep(.57,.89,d);
	float light=exp(-24.*dot(p+vec2(.29,.43),p+vec2(.29,.43)));
	float arc=exp(-130.*pow(abs(d-.74),2.))*smoothstep(.0,.5,p.y);
	ALBEDO=mix(vec3(.004,.045,.069),vec3(.39,.65,.73),shell)+vec3(1.8*light+arc+.034);
	ALPHA=energy*(1.-smoothstep(.88,1.,d))*min(.97,.39+.47*shell+.94*light+.59*arc);
}
