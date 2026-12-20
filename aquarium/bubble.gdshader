shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	float rim=pow(1.-max(dot(n,v),0.),1.7);
	vec3 r=reflect(-v,n);
	float sky=smoothstep(.2,.85,r.y);
	float glint=pow(max(0.,dot(r,normalize(vec3(-.52,.78,.34)))),46.);
	float glint2=pow(max(0.,dot(r,normalize(vec3(.21,-.8,-.52)))),18.);
	float line=exp(-abs(r.y+.24)*22.);
	vec3 c=mix(vec3(.012,.12,.19),vec3(.46,.9,1.),sky);
	c+=rim*vec3(.18,.53,.56)+glint*1.6+glint2*.76+line*.18;
	ALBEDO=c;
	ALPHA=clamp(.075+.65*rim+.24*sky+glint+.44*glint2+.1*line,0.,1.)*smoothstep(.12,.42,length(VERTEX))*(1.-smoothstep(4.,5.8,length(VERTEX)));
}