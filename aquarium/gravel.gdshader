shader_type spatial;
varying vec3 p;
float hash(vec2 point){return fract(sin(dot(point,vec2(62.9,117.2)))*43758.54);}
void vertex(){p=VERTEX;}
void fragment(){
	float g=hash(floor(p.xz*21.));
	float shade=sin(p.x*1.8+p.z)*cos(p.z*2.1)+sin(p.z*.86+p.x);
	vec3 sand=mix(vec3(.32,.24,.14),vec3(.69,.54,.31),clamp(.47+.13*shade+.17*g,0.,1.));
	vec3 moss=mix(vec3(.085,.19,.026),vec3(.34,.47,.084),.55+.18*shade);
	vec2 q=p.xz*4.7+sin(p.zx*2.3+TIME*.55);
	float caustic=pow(max(0.,1.-abs(sin(q.x+TIME)+cos(q.y-TIME*.69))),5.);
	vec3 base=mix(sand,moss,smoothstep(.19,.55,p.y+.07*shade));
	ALBEDO=mix(base*vec3(.49,.87,.88)+vec3(.14,.24,.19)*caustic,base,smoothstep(-.35,.03,p.y))*(.85+.21*g);
	ROUGHNESS=.94;
}
