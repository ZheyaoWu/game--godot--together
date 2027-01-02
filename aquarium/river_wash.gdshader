shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
	float reach=length(max(abs(p)-vec2(17.63,11.63),vec2(0.)));
	float ripple=texture(field,p*.048+TIME*vec2(.012,-.018)).r
		+texture(field,p.yx*.085+TIME*vec2(.018,.011)).r;
	float shine=1.-smoothstep(.008,.057+min(.055,fwidth(ripple)),abs(ripple-1.046));
	float bounce=exp(-reach*.24)*(.45+.36*ripple);
	float slot=exp(-reach*2.1);
	ALBEDO=tint*(.048+.88*shine)+vec3(1.92,.86,.22)*slot+vec3(.47,.22,.045)*shine*exp(-reach*.36)+vec3(.11,.072,.039)*exp(-reach*.49);
	ALPHA=clamp(bounce*(.61+.31*shine)+slot,.0,.92)*(1.-smoothstep(5.,8.,reach));
}
