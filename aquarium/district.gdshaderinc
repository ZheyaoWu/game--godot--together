uniform vec4 district=vec4(0.,-21.84,0.,5.);
uniform sampler2D tree_shade : filter_linear,repeat_disable;
uniform sampler2D buildings : filter_linear,repeat_disable;
float tower(vec2 uv){return textureLod(buildings,(uv+vec2(160.,233.))/320.,0.).r*96.;}
float exposure_at(vec3 pos){
	if(abs(pos.x)>159. || pos.z< -231. || pos.z>86.)return .7;
	float h=pos.y+44.;
	float cover=0.;
	vec2 dir=vec2(.23+1.19*sun_x,.62+gold*.72);
	float stride=.51;
	for(int i=0;i<9;i++){
		float y=tower(pos.xz+dir*stride)-h-stride;
		cover=max(cover,smoothstep(-.54,.78,y));
		stride*=1.64;
	}
	return 1.-cover*.86;
}
// Trace the nearest opposing facade in the district height field.
vec3 city_image(vec3 source,vec3 ray,float night){
	vec3 sky=mix(vec3(.79,.854,.92),vec3(.2,.39,.64),smoothstep(.08,.86,ray.y));
	vec3 result=mix(vec3(.068,.077,.083),sky,smoothstep(-.09,.055,ray.y));
	float t=1.35;
	for(int j=0;j<7;j++){
		vec3 q=source+t*ray;
		float roof=tower(q.xz);
		if(roof>1.&&roof>q.y+44.&&q.y> -42.8){
			vec2 u=vec2(q.x+q.z,q.y)/vec2(1.27,1.84);
			vec2 edge=abs(fract(u)-.5);
			float glass=1.-smoothstep(.24,.39,max(edge.x,edge.y));
			float trim=smoothstep(.39,.458,edge.y);
			float frame=1.-smoothstep(.015,.035,edge.x);
			result=mix(vec3(.23,.21,.185),vec3(.037,.058,.076),glass);
			result*=1.-.54*trim-.42*frame*glass;
			result+=glass*vec3(.072,.097,.122)*smoothstep(.03,.49,edge.y);
			result+=night*vec3(.87,.43,.13)*glass*step(.54,fract(dot(floor(u),vec2(.174,.548))));
			break;
		}
		t*=1.62;
	}
	return result*(day+.12);
}
