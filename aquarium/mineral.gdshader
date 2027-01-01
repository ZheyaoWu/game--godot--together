shader_type spatial;
uniform int stone=0;
uniform bool pavement=false;
varying vec3 p;
// Stone and grout share the same polished finish.
void vertex(){
	p=VERTEX;
	if(pavement) p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 v){
	vec3 h=fract(v.xyx*vec3(.1031,.1079,.0919));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise2(vec2 v){
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float cloud(vec2 v){
	float sum=0.;
	for(int i=0;i<5;i++){
		sum+=noise2(v)*exp2(-1.-float(i));
		v=mat2(vec2(1.76,1.23),vec2(-1.23,1.76))*v+1.94;
	}
	return sum;
}
void fragment(){
	vec2 uv=p.xz+p.y*vec2(.77,.38);
	vec2 grid=uv/vec2(10.2,6.8);
	vec2 edge=abs(fract(grid+.5)-.5);
	vec2 fw=max(fwidth(grid),vec2(.0001));
	float seam=pavement?1.-smoothstep(.0,1.2,min(edge.x/fw.x,edge.y/fw.y)):0.;
	vec2 q=uv*(pavement?.166:.41);
	if(pavement) q+=floor(grid)*.54;
	float a=cloud(q);
	float b=cloud(q*1.91+a*3.);
	float c=cloud(q*vec2(.57,1.6)+vec2(b,a)*1.87);
	float hair=abs(c-.478);
	float line=1.-smoothstep(.001,.005+min(.024,fwidth(c)),hair);
	float ore=smoothstep(.33,.71,b)*smoothstep(.39,.6,a);
	float glint=mix(noise2(q*64.),.5,smoothstep(.004,.021,length(fwidth(q))));
	vec3 dye;
	if(stone==0){
		dye=mix(vec3(.003,.009,.029),vec3(.054,.115,.225),smoothstep(.29,.81,c));
		dye+=vec3(.08,.25,.43)*ore+vec3(.013,.148,.49)*smoothstep(.65,.84,b+.18*a)*glint;
		dye+=vec3(.68,.38,.14)*line*smoothstep(.46,.68,b);
	}else if(stone==1){
		dye=mix(vec3(.009,.012,.014),vec3(.083,.073,.065),ore);
		dye+=vec3(.47,.45,.42)*line*smoothstep(.35,.65,b);
	}else if(stone==2){
		dye=mix(vec3(.006,.025,.014),vec3(.158,.411,.225),smoothstep(.38,.75,b));
		dye+=vec3(.29,.38,.22)*line*b;
		EMISSION=dye*(.15+ore*3.);
	}else{
		dye=vec3(.45,.37,.28)*(.49+.5*c+.41*glint);
	}
	ALBEDO=dye*(.85+.22*glint)*(1.-.27*seam);
	// Polished stone is a dielectric. Broaden the window highlight without
	// changing the luminous wall slabs, countertop or the matte plinth.
	ROUGHNESS=stone==3?.81:(pavement?.47+.064*b:.166+.11*b)+.05*seam;
	SPECULAR=pavement?.24:.53;
	if(stone==0) EMISSION=dye*vec3(.011,.034,.082);
	METALLIC=(pavement||stone==3)?.0:.16;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(a-.5,.0,b-.5)*.013);
}
