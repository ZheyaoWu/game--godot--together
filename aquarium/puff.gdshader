shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform vec3 star;
varying vec3 norm;
void vertex(){norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	float light=dot(norm,normalize(vec3(star.x,.8,.4)))+.18*norm.y;
	vec3 shade=mix(vec3(.04,.062,.135),vec3(.49,.67,.85),day);
	shade=mix(shade,vec3(.49,.31,.34),gold);
	vec3 cap=mix(vec3(.2,.28,.45),vec3(1.,.98,.9),day);
	cap=mix(cap,vec3(1.,.77,.45),gold);
	vec3 puff=mix(shade,cap,smoothstep(-.56,.68,light));
	puff+=.11*pow(1.-abs(dot(NORMAL,VIEW)),3.)*day;
	ALBEDO=mix(puff,puff*vec3(.37,.41,.52),rain);
}
