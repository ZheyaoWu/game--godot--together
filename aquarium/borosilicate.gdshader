shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
void fragment(){
	vec3 n=normalize(NORMAL);
	float f=1.-abs(dot(n,VIEW));
	vec3 r=reflect(-VIEW,n);
	float strip=pow(abs(dot(r,normalize(vec3(-.6,.76,.28)))),23.);
	float window=pow(abs(r.x),24.)+.56*pow(abs(r.y),12.);
	float sheen=strip+window*.64;
	vec3 ink=mix(vec3(.025,.16,.19),vec3(.62,.92,.95),f);
	ALBEDO=ink+vec3(1.16,1.23,1.27)*sheen;
	ALPHA=min(.87,.075+.58*f*f+.49*sheen);
}
