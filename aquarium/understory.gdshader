shader_type spatial;
render_mode cull_disabled;
uniform bool mineral;
uniform bool fallen;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(!mineral && !fallen) VERTEX.x+=.082*UV.y*UV.y*sin(TIME*1.6+world.z*1.6+world.x*.79);
}
void fragment(){
	vec3 c=pow(COLOR.rgb,vec3(2.04));
	float grain=fract(52.982*fract(dot(world.xz+world.y,vec2(87.73,12.22))));
	if(mineral){
		vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL=normalize(mix(NORMAL,face*sign(dot(face,NORMAL)),.56));
		float wet=1.-smoothstep(.03,.23,world.y);
		ALBEDO=c*(.67+.36*UV.y+.31*grain)*(1.-.38*wet);
		ROUGHNESS=.82-.48*wet;
	}else{
		float vein=1.-smoothstep(.0,.113,abs(UV.x));
		float light=.38+.72*smoothstep(.02,.77,UV.y)+.14*vein;
		NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)+mat3(VIEW_MATRIX)*vec3(.0,.76,.0));
		ALBEDO=c*(fallen?.82:light)*(.91+.16*grain+.19*vein);
		BACKLIGHT=ALBEDO*(fallen?.06:.39);
		ROUGHNESS=.92;
	}
	SPECULAR=.16;
}
