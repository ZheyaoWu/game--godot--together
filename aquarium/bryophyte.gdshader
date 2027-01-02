shader_type spatial;
render_mode cull_disabled;
uniform bool blade=false;
varying vec3 local;
void vertex(){
	local=VERTEX;
	if(blade){
		float gust=dot(local,vec3(.77,.44,.15))+TIME*.93;
		VERTEX+=UV2.x*vec3(.043*sin(gust),.022*sin(1.56*gust+UV2.y),.082*cos(gust+UV2.y));
	}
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
		float stem=(1.-smoothstep(.014,.063,u))*(1.-smoothstep(.04,.39,fwidth(u)));
		float rachis=(UV.y-.139*u-.093*u*u)*7.+shade*.126+UV.x*.16;
		float branches=abs(fract(rachis)-.5);
		float veins=(1.-smoothstep(.009,.075,branches))*(1.-smoothstep(.19,.69,fwidth(rachis)));
		float edge=smoothstep(.78,1.,u);
		float shine=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		c*=.49+.49*UV.y+.36*shade+.14*grains-.11*u;
		c+=vec3(.086,.092,.014)*(stem*(1.-UV.y)+.33*veins*(1.-u*u));
		c+=vec3(.033,.048,.006)*edge*(.37+shade);
		ROUGHNESS=.48+grains*.17+u*.105;
		SPECULAR=.182;
		BACKLIGHT=c*vec3(.64,.72,.38);
		EMISSION=c*(.062+.23*shine);
	}else{
		c*=.31+.83*shade+.32*grains;
		c*=.64+.41*smoothstep(.29,.83,local.z);
		ROUGHNESS=.964;
		SPECULAR=.068;
	}
	ALBEDO=c;
}
