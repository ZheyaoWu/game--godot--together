shader_type spatial;
render_mode unshaded;
uniform bool roof=false;
uniform float day;
uniform float gold;
uniform float rain;
varying vec3 n;
varying vec3 local;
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

void vertex(){
	local=VERTEX;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=vec2(UV.x*17.,local.y);
	float weather=grain(p*.8)+.51*grain(p*3.1);
	vec2 brick=vec2(p.x*1.55+floor(p.y*3.8)*.5,p.y*3.8);
	float mortar=smoothstep(.42,.49,max(abs(fract(brick.x)-.5),abs(fract(brick.y)-.5)));
	float value=.54+.29*weather+.115*grain(p*17.)+.14*rand2(floor(brick));
	float azimuth=max(0.,dot(normalize(n),normalize(vec3(.81,.43,.22))));
	vec3 c=roof?vec3(.113,.061,.037):vec3(.59,.511,.406);
	c*=value*(1.-mortar*.27)*(.35+azimuth*.85);
	c*=.76+.24*smoothstep(-5.,-1.8,p.y);
	c=mix(c,vec3(.38,.52,.65),.095+.23*rain);
	ALBEDO=c*mix(vec3(.062,.091,.17),mix(vec3(1.),vec3(1.3,.73,.39),gold),day);
}
