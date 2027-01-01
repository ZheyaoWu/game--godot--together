shader_type spatial;
uniform float board_width=1.;
uniform vec3 honey:source_color=vec3(.69,.45,.27);
uniform int cut=0;
varying vec2 p;
uniform vec2 floor_half=vec2(0.);
varying vec2 edge_dist;
void vertex(){
	edge_dist=VERTEX.xz;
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
	vec2 board=vec2(8.,1.);
	vec2 id,uv;
	float pixel=max(length(dFdx(p)), length(dFdy(p)));
	if(cut==1){
		// Alternating six-plank diagonals. Each run terminates at the side of the next.
		q=vec2(q.x+q.y,q.y-q.x)*.70710678;
		bool crosscut=mod(floor(q.x)+floor(q.y),12.)>=6.;
		if(crosscut) q=q.yx-vec2(6.,0.);
		q.x+=floor(q.y);
		id=floor(q/vec2(12.,1.))+float(crosscut)*347.;
		uv=mod(q,vec2(12.,1.));
		board.x=12.;
	}else if(cut==2){
		float row=floor(q.x/5.);
		float sign_x=mod(row,2.)*2.-1.;
		q.y=(q.y-sign_x*(q.x-5.*row))*.70710678;
		q.x*=1.41421356;
		board.x=7.0710678;
		id=vec2(row,floor(q.y));
		uv=mod(q,board);
	}else{
		q.x+=floor(q.y)*(cut==3? 2.66667:3.31);
		id=floor(q/board);
		uv=mod(q,board);
	}
	float seed=rand2(id);
	q=uv+seed*79.;
	vec2 d=(uv-vec2(1.+seed*5.8,.21+.55*rand2(id+1.)))*vec2(.34,1.);
	float knot=length(d);
	float v=uv.y+seed*18.+grain(q*vec2(.45,2.))*.11+.27*d.y*exp(-knot*4.);
	float rings=v*85.+grain(vec2(q.x*.7,v*6.))*4.5;
	float detail=1.-smoothstep(.01,.07,pixel);
	float threads=grain(vec2(q.x*3.,v*115.))-.5;
	float lines=sin(rings)*.072+threads*.2+.04*sin(v*291.);
	float tone=.79+seed*.316+detail*lines+.17*(grain(vec2(q.x*.67,v*9.))-.5);
	tone-=exp(-knot*14.)*(.37+.2*cos(110.*knot));
	vec2 border=min(uv,board-uv);
	float edge=min(border.x,border.y);
	float seam=smoothstep(.001,.009+min(pixel*.36,.032),edge);
	float rim=(1.-smoothstep(.002,.024,edge))*detail;
	vec2 bevel=step(border,border.yx)*sign(board*.5-uv)*rim;
	float line=mix(.35,.94,smoothstep(.008,.15,pixel));
	ALBEDO=honey*tone*mix(line,1.,seam);
	if(floor_half.x>0.){
		vec2 d=floor_half-abs(edge_dist);
		float inset=min(d.x,d.y);
		ALBEDO*=.54+.23*smoothstep(0.,1.1,inset)+.23*smoothstep(.4,5.5,inset);
	}
	float coating=floor_half.x>0.?1.:0.;
	float pore=grain(vec2(q.x*6.,v*52.))-.5;
	ALBEDO*=1.+.079*pore*detail;
	ROUGHNESS=.55-.065*coating+.073*threads*detail+seed*.066+rim*.11;
	SPECULAR=.29-.041*coating;
	NORMAL_MAP=vec3(.5-.11*bevel.x,.5+detail*lines*.103-.11*bevel.y,.99);
}
