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
	float shine=exp(-abs(ripple-1.05)*16.);
	float bounce=exp(-reach*.24)*(.45+.36*ripple);
	float slot=exp(-reach*2.1);
	ALBEDO=tint*(.11+.33*shine)+vec3(.63,.38,.16)*slot;
	ALPHA=clamp(bounce*(.54+.27*shine)+slot,.0,.92)*(1.-smoothstep(5.,8.,reach));
}
