shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying vec3 axis;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	tint=COLOR.rgb*(.64+.31*VERTEX.y+.14*sin(p.x+2.1*p.z));
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	VERTEX.x+=.021*UV.y*sin(p.z+p.x*.7+TIME*1.3);
}
void fragment(){
	// Vary leaf pairs along the midrib, filtering into solid masses at distance.
	vec2 uv=vec2(abs(UV.x),UV.y);
	float id=floor((uv.y-.31*uv.x)*6.);
	float mid=fract((uv.y-.31*uv.x)*6.)-.5;
	float lobes=uv.x/(.78+.19*sin(id*5.31)-.42*uv.y)+mid*mid*2.;
	float lod=smoothstep(.02,.18,fwidth(UV.y));
	if(mix(lobes,uv.x*.9,lod)>1. && uv.x>.093) discard;
	vec3 n=normalize(axis+vec3(.15*mid,.18,.07*mid));
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	ALBEDO=pow(max(tint,vec3(.0)),vec3(1.76))*(.89+.12*sin(id*7.4)+.19*n.y);
	BACKLIGHT=.34*ALBEDO;
	ROUGHNESS=.81;
	SPECULAR=.11;
}
