float cell(vec2 point){
	vec3 a=fract(point.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float field(vec2 q){
	vec2 i=floor(q),f=smoothstep(vec2(0.),vec2(1.),fract(q));
	return mix(mix(cell(i),cell(i+vec2(1.,0.)),f.x),mix(cell(i+vec2(0.,1.)),cell(i+1.),f.x),f.y);
}
