shader_type spatial;
varying vec3 p;
varying float slope;
float hash3(vec3 q){
	q=fract(q*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float grain(vec3 v){
	vec3 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
	return mix(mix(mix(hash3(i),hash3(i+x),f.x),mix(hash3(i+y),hash3(i+y+x),f.x),f.y),
		mix(mix(hash3(i+z),hash3(i+z+x),f.x),mix(hash3(i+z+y),hash3(i+1.),f.x),f.y),f.z);
}
void vertex(){
	p=VERTEX;
	slope=NORMAL.y;
}
void fragment(){
	float low=grain(p*7.);
	float fleck=grain(p*46.);
	float grit=grain(p*184.);
	float bed=p.y+.18*p.x-.09*p.z;
	float layer=grain(vec3(p.x*6.,bed*57.+1.7*low+.32*fleck,p.z*7.));
	float seam=smoothstep(.68,.79,layer);
	float moss=smoothstep(.52,.69,low+.33*(fleck-.5)+.2*(grit-.5)+.11*slope)*smoothstep(.0,.072,p.y);
	float wet=1.-smoothstep(.003,.062,p.y+.024*fleck-.017*low);
	vec3 rock=COLOR.rgb*(.48+.45*layer+.34*fleck+.26*grit-.32*seam);
	rock+=vec3(.095,.088,.075)*smoothstep(.78,.93,grit)*fleck;
	vec3 lichen=mix(vec3(.036,.073,.019),vec3(.21,.27,.052),fleck*grit*1.35);
	ALBEDO=mix(rock,lichen,moss)*mix(1.,.66,wet);
	float relief=.22*layer+.19*fleck+.12*grit-.25*seam+.17*moss;
	NORMAL=normalize(NORMAL-.21*(dFdx(relief)*vec3(1,0,0)-dFdy(relief)*vec3(0,1,0)));
	ROUGHNESS=mix(.85,.48,wet)+.09*(grit-.5);
	SPECULAR=mix(.25,.06,1.-smoothstep(-.35,-.05,p.y));
}
