shader_type spatial;
uniform vec3 shade:source_color;
uniform float unit=1.;
varying vec3 p;
float mottle(vec3 q){
	return sin(q.x+cos(q.z*1.7))*cos(q.y+sin(q.x*1.9))*sin(q.z+q.y);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz/unit;
	if(unit>1.) p.y+=5./unit;
	VERTEX*=1.+.21*mottle(p*9.);
	VERTEX.y=clamp(VERTEX.y*1.32,-.42,.425);
}
void fragment(){
	float pat=mottle(p*17.)*.19+mottle(p*55.)*.095+mottle(p*163.)*.076;
	float green=smoothstep(.16,.32,p.y+.34*mottle(p*7.)+pat*.55);
	ALBEDO=mix(shade,vec3(.115,.159,.035),green)*(.87+pat+.15*smoothstep(.01,.08,p.y));
	float wet=1.-smoothstep(-.02,.072,p.y+pat*.076);
	ALBEDO*=1.-wet*.32;
	ROUGHNESS=mix(.89,.31,wet);
}
