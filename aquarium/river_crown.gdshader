shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying vec3 axis;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	tint=COLOR.rgb*(.76+.26*VERTEX.y+.17*sin(p.x+2.1*p.z));
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	VERTEX.x+=.021*UV.y*sin(p.z+p.x*.7+TIME*1.3);
}
void fragment(){
	// Vary leaf pairs along the midrib, filtering into solid masses at distance.
	vec2 uv=vec2(abs(UV.x),UV.y);
	vec2 grid=vec2(UV.x*2.63,uv.y*6.31);
	vec2 cell_id=floor(grid);
	float id=dot(cell_id,vec2(7.24,4.17))+axis.z*8.;
	vec2 cell=fract(grid)-.5+vec2(.089*sin(id),.088*cos(id));
	float mid=cell.y;
	cell.y+=.39*cell.x*sin(id);
	float shell=length(vec2(UV.x*.82,(uv.y-.5)*1.68));
	float dist=length(cell*vec2(1.94,1.68));
	float lod=smoothstep(.038,.17,fwidth(UV.y));
	float edge=mix(dist,.74+.16*cos(id),lod)+smoothstep(.54,1.04,shell+.15*cos(id))*.58;
	if(edge>1. && uv.x>.022) discard;
	vec3 n=normalize(axis+vec3(.15*mid,.18,.07*mid));
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	ALBEDO=pow(max(tint,vec3(.0)),vec3(1.76))*(.91+.18*sin(id*7.4)+.16*n.y+.18*cell.x);
	BACKLIGHT=.34*ALBEDO;
	ROUGHNESS=.81;
	SPECULAR=.11;
}
