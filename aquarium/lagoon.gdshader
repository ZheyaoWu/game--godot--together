shader_type canvas_item;
void fragment(){
	vec2 p=UV-.5;
	float x=UV.x+.29*UV.y+.029*sin(.52*TIME+UV.x*7.);
	float sun=pow(.5+.5*sin(21.*x+sin(42.*x+.45*TIME)),4.);
	float shaft=(.53*sun+.28*pow(.5+.5*cos(x*86.-.22*TIME),7.))*(1.-UV.y);
	float shade=smoothstep(.19,.79,length(p))*.48+.23*smoothstep(.58,1.,UV.y);
	float band=smoothstep(.63,.91,UV.y);
	shade+=.39*band;
	COLOR=vec4(mix(vec3(.008,.056,.093),vec3(.93,1.,.79),shaft),shade+.14*shaft);
}
