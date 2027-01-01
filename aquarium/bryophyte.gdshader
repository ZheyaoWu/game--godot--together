shader_type spatial;
render_mode cull_disabled;
uniform bool blade=false;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
float hash(vec2 q){
	vec3 p=fract(q.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float moss(vec2 q){
	vec2 i=floor(q);
	vec2 f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	vec2 seed=local.xy+local.z*vec2(.72,-.81);
	float grains=moss(seed*46.);
	float shade=moss(seed*4.)*.59+moss(seed*17.)*.41;
	vec3 c=COLOR.rgb;
	if(blade){
		float u=abs(UV.x);
		float stem=1.-smoothstep(.012,.092+fwidth(u)*.21,u);
		float branches=abs(fract((UV.y-.198*u-.043*u*u)*8.+shade*.19)-.5);
		float veins=(1.-smoothstep(.014,.079,branches))*(1.-smoothstep(.04,.23,fwidth(UV.y)));
		c*=.51+.52*UV.y+.23*shade+.19*grains-.18*u;
		c+=vec3(.069,.082,.013)*(stem*(1.-UV.y)+.39*veins);
		ROUGHNESS=.57+grains*.19;
		SPECULAR=.155;
		BACKLIGHT=c*.36;
	}else{
		c*=.31+.83*shade+.32*grains;
		c*=.64+.41*smoothstep(.29,.83,local.z);
		ROUGHNESS=.964;
		SPECULAR=.068;
	}
	ALBEDO=c;
}
