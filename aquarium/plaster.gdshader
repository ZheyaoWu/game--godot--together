shader_type spatial;
render_mode unshaded;
void fragment(){
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float key=dot(n,normalize(vec3(.58,-.82,.37)));
	float ao=.54+.38*key+.075*n.z;
	ALBEDO=COLOR.rgb*ao+vec3(.081,.066,.041)*pow(max(0.,key),18.);
}
