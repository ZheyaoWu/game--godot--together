shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float day;
uniform float rain;
uniform float gold;
uniform float quiet;
varying vec3 tint;
varying vec3 n;
void vertex(){
	tint=INSTANCE_CUSTOM.a>.5?INSTANCE_CUSTOM.rgb:COLOR.rgb;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	float lamp=step(.75,max(tint.r,tint.b))*step(.22,abs(tint.r-tint.b));
	float light=.42+.27*abs(n.y)+lamp*1.35;
	ALBEDO=tint*light*(1.-.43*quiet-.14*rain);
}
