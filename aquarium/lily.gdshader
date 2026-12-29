shader_type spatial;
render_mode cull_disabled;
void vertex(){
	VERTEX.y+=.005*sin(TIME*1.3+VERTEX.x*4.+VERTEX.z*2.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float sector=a*9.+.32*sin(r*7.+a*3.);
	float veins=1.-smoothstep(.025,.11+fwidth(sector),abs(sin(sector)));
	float branch=sin(sector*5.+r*48.)*sin(sector*5.-r*48.);
	vec3 green=mix(vec3(.17,.36,.043),vec3(.029,.175,.051),r);
	green+=vec3(.075,.095,.018)*(.5+.5*sin(3.*a+COLOR.r*19.));
	green+=vec3(.19,.19,.048)*(veins*(1.-r)*.76+.7*smoothstep(.945,1.,r)+.8*exp(-r*29.));
	ALBEDO=green*(.77+.36*COLOR.r+.1*branch);
	vec2 bead=(p-vec2(.34,.41)*sin(COLOR.r*46.))*vec2(1.,1.17);
	float dew=1.-smoothstep(.049,.064,length(bead));
	ALBEDO=mix(ALBEDO,green*1.4+vec3(.26,.32,.26)*smoothstep(.008,.047,bead.x+bead.y),dew);
	ROUGHNESS=mix(.46,.09,dew);
}
