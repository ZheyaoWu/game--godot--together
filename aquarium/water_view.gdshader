shader_type spatial;
render_mode unshaded,depth_draw_never,cull_front;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
varying vec3 local_pos;
void vertex(){ local_pos=VERTEX; }
void fragment(){
	// Intersect the eye ray with the entry face of the water volume.
	vec3 dir=normalize((inverse((VIEW_MATRIX*MODEL_MATRIX))*vec4(VIEW,0.)).xyz);
	vec3 half_box=vec3(4.15,1.64,1.472);
	vec3 path=(half_box-sign(dir)*local_pos)/max(abs(dir),vec3(.00001));
	float d=min(path.x,min(path.y,path.z));
	vec3 axis=path.x==d?vec3(1,0,0):(path.y==d?vec3(0,1,0):vec3(0,0,1));
	vec3 n=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*(axis*sign(dir)));
	float thickness=min(length(VERTEX),length(mat3((VIEW_MATRIX*MODEL_MATRIX))*(dir*d)));
	vec3 bent=refract(-VIEW,n,1./1.333);
	vec3 entry=VERTEX+VIEW*thickness;
	vec3 end=entry+bent*thickness*max(.01,dot(VIEW,n))/max(.01,-dot(bent,n));
	vec4 clip=PROJECTION_MATRIX*vec4(end,1.);
	vec2 uv=clip.xy/max(clip.w,.0001)*.5+.5;
	vec2 shift=uv-SCREEN_UV;
	uv=SCREEN_UV+shift*min(1.,.045/max(.00001,length(shift)));
	float z=texture(depth_map,uv).r;
	vec4 point=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
	float ok=smoothstep(-.03,.03,VERTEX.z-point.z/max(point.w,.00001));
	// Avoid pulling silhouettes of the occupants into the refracted background.
	for(int i=1;i<5;i++){
		vec2 sample_uv=mix(SCREEN_UV,uv,float(i)*.2);
		float sample_z=texture(depth_map,sample_uv).r;
		vec4 q=INV_PROJECTION_MATRIX*vec4(sample_uv*2.-1.,sample_z,1.);
		ok=min(ok,smoothstep(-.08,.015,VERTEX.z-q.z/max(q.w,.00001)));
	}
	vec3 see=texture(scene,mix(SCREEN_UV,uv,ok)).rgb;
	float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
	ALBEDO=see*exp(-vec3(.059,.014,.009)*thickness)+vec3(.003,.009,.012)*thickness+rim*.07;
	ALPHA=.97;
}
