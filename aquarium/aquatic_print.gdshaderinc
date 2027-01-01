// A pair of koi turning between lily pads, shared by round and rectangular frames.
vec3 pond_print(vec2 p){
	vec3 paint=mix(vec3(.029,.205,.255),vec3(.17,.54,.48),p.y);
	for(int i=0;i<2;i++){
		vec2 q=i==0?p:1.-p;
		vec2 lily=q-vec2(.16,.19);
		float radius=length(lily);
		if(radius<.16 && abs(lily.x+.4*lily.y)>.28*lily.y) paint=vec3(.52,.65,.34)-radius*.7;
		float ripple=abs(fract(radius*16.)-.5);
		if(radius>.17 && radius<.36 && ripple<.041) paint+=.072;
		float u=(q.x-.23)/.61;
		float v=q.y-.31-.085*cos(4.7*u+.4);
		float width=.163*sqrt(max(0.,1.-pow(abs(2.*u-1.),2.)))*(1.-u);
		if(u>0. && u<1. && abs(v)<width) {
			paint=vec3(1.,.915,.735);
			if(sin(17.*u+7.*v)+cos(31.*v+u*9.)>.23 || (i==1 && u<.31)) paint=vec3(.95,.286,.095);
			if(length(vec2(u-.147,abs(v)-.059))<.014) paint=vec3(.038,.08,.08);
		}
		if(u>.85 && u<1.13 && abs(v)<.42*(u-.85) && abs(v)>.85*(u-1.04)) paint=vec3(.96,.76,.49);
	}
	return paint;
}
