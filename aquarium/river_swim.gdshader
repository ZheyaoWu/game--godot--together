shader_type spatial;
render_mode cull_disabled,unshaded;
varying vec3 coat;
varying vec3 fin;
varying vec3 local;
varying float breed;
void vertex(){
	local=VERTEX;
	coat=COLOR.rgb;
	fin=INSTANCE_CUSTOM.rgb;
	breed=floor(INSTANCE_CUSTOM.a);
	float beat=TIME*(7.6+fract(INSTANCE_CUSTOM.a)*3.9)+fract(INSTANCE_CUSTOM.a)*7.4;
	float wave=1.-smoothstep(-1.05,.32,local.x);
	VERTEX.z+=wave*(.19*sin(beat+local.x*3.8)+.033*sin(beat*1.65+local.y*7.));
}
void fragment(){
	vec3 c=coat;
	float x=local.x;
	float y=local.y;
	if(UV.y>.5){
		c=fin*(.68+.32*cos(UV.x*58.))+.035;
		if(breed==19.) c=mix(vec3(.02),vec3(.8),step(.0,cos(UV.x*13.)));
	}else{
		float shine=exp(-55.*abs(y-.056));
		if(breed>=16. && breed<=21.){
			c=mix(vec3(.34,.38,.38),coat,.6);
			if(breed<19.){
				if(y<.015 && (breed==17. || x<-.03)) c=vec3(.83,.024,.01);
				if(abs(y-.037)<.042) c=breed==18.?vec3(.03,.92,.64):vec3(.01,.62,1.25);
			}else if(breed==19. && x>.19) c=vec3(.9,.035,.018);
			else if(breed==20. && abs(y)<.058) c=vec3(.025);
			else if(breed==21.) c=vec3(.96,.164,.022);
		}
		if(breed<16.) c=mix(c,vec3(.66,.65,.51),smoothstep(.0,.45,x)*.5);
		c*=max(.16,1.-2.7*abs(y));
		c+=vec3(.34,.49,.55)*shine;
		float eye=distance(local.xy,vec2(.383,.026));
		if(eye<.065) c=vec3(.71,.53,.21);
		if(eye<.046) c=vec3(.013);
		if(distance(local.xy,vec2(.399,.046))<.014) c=vec3(.85,.93,.97);
	}
	ALBEDO=c*1.1;
}
