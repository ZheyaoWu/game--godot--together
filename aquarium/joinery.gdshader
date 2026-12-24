shader_type spatial;
uniform float board_width=1.;
uniform vec3 honey:source_color=vec3(.69,.45,.27);
varying vec2 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz/board_width;
}
float rand2(vec2 a){
	vec3 k=fract(a.xyx*vec3(.1031,.11369,.13787));
	k+=dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float grain(vec2 u){
	vec2 id=floor(u), r=fract(u);
	r=r*r*(3.-2.*r);
	return mix(mix(rand2(id),rand2(id+vec2(1,0)),r.x),mix(rand2(id+vec2(0,1)),rand2(id+vec2(1)),r.x),r.y);
}
void fragment(){
	vec2 q=p+vec2(0.,.5);
	q.x+=floor(q.y)*3.31;
	vec2 id=floor(q/vec2(8.,1.));
	vec2 uv=fract(q/vec2(8.,1.))*vec2(8.,1.);
	float seed=rand2(id);
	vec2 d=(uv-vec2(1.+seed*5.8,.21+.55*rand2(id+1.)))*vec2(.34,1.);
	float knot=length(d);
	float v=uv.y+seed*18.+grain(q*vec2(.45,2.))*.11+.27*d.y*exp(-knot*4.);
	float rings=v*85.+grain(vec2(q.x*.7,v*6.))*4.5;
	float detail=1.-smoothstep(.01,.07,fwidth(q.y));
	float threads=grain(vec2(q.x*3.,v*115.))-.5;
	float lines=sin(rings)*.072+threads*.2+.04*sin(v*291.);
	float tone=.86+seed*.22+detail*lines+.17*(grain(vec2(q.x*.67,v*9.))-.5);
	tone-=exp(-knot*14.)*(.37+.2*cos(110.*knot));
	vec2 border=min(uv,vec2(8.,1.)-uv);
	float edge=min(border.x,border.y);
	float seam=smoothstep(.003,.013+min(fwidth(edge)*.45,.013),edge);
	ALBEDO=honey*tone*mix(.29,1.,seam);
	ROUGHNESS=.53+.09*threads;
	NORMAL_MAP=vec3(.5,.5+detail*lines*.32,.99);
}
