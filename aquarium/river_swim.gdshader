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
	float beat=fract(INSTANCE_CUSTOM.a)*6.378;
	float wave=1.-smoothstep(-1.05,.32,local.x);
	float recoil=sin(beat+local.x*4.3);
	VERTEX.z+=wave*COLOR.a*(.251*recoil+.025*sin(beat*2.+local.y*7.))-.018*sin(beat)*local.x;
	VERTEX.x+=wave*.038*recoil*recoil;
	VERTEX.y+=wave*.016*cos(beat+local.x*2.7)*COLOR.a;
}
void fragment(){
	vec3 c=coat;
	float x=local.x;
	float y=local.y;
	if(UV.y>.5){
		c=fin*(.68+.32*cos(UV.x*58.))+.035;
		if(breed>=16. && breed<=18.) c=mix(vec3(.016,.056,.065),vec3(.082,.23,.25),.5+.5*cos(UV.x*49.));
		if(breed==19.) c=mix(vec3(.02),vec3(.8),step(.0,cos(UV.x*13.)));
	}else{
		float shine=exp(-55.*abs(y-.056));
		if(breed>=16. && breed<=21.){
			c=mix(vec3(.029,.056,.072),coat,.18);
			if(breed<19.){
				if(y<.016 && (breed==17. || x<.035)) c=vec3(1.87,.006,.002);
				if(abs(y-.037)<.052) c=breed==18.?vec3(.03,.92,.64):vec3(.002,.79,2.56);
				if(y>.09) c*=vec3(.28,.42,.51);
			}else if(breed==19. && x>.19) c=vec3(.9,.035,.018);
			else if(breed==20. && abs(y)<.058) c=vec3(.025);
			else if(breed==21.) c=vec3(.96,.164,.022);
		}
		if(breed<16.) c=mix(c,vec3(.66,.65,.51),smoothstep(.0,.45,x)*.5);
		c*=max(.16,1.-2.7*abs(y));
		c+=vec3(.04,.21,.29)*shine;
		float eye=distance(local.xy,vec2(.383,.026));
		if(eye<.065) c=vec3(.71,.53,.21);
		if(eye<.046) c=vec3(.013);
		if(distance(local.xy,vec2(.399,.046))<.014) c=vec3(.85,.93,.97);
	}
	vec3 pos=MODEL_MATRIX[3].xyz;
	float angle=abs(dot(VIEW,NORMAL));
	float band=sin(dot(pos,vec3(.34,.27,.48))+.83*TIME);
	float glint=pow(max(.0,band*.64+.36*angle),5.);
	if(breed>=16. && breed<=18. && UV.y<.5){
		float flash=exp(-36.*abs(y-.05))*smoothstep(.27,.86,angle);
		c=c*(.74+.27*angle)+vec3(.19,.72,.94)*flash*(.26+glint);
	}
	ALBEDO=c*(1.09+.26*glint)+vec3(.09,.25,.29)*glint*smoothstep(.01,.18,y);
}
