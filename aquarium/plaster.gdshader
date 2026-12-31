shader_type spatial;

void fragment(){
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float key=dot(n,normalize(vec3(.58,-.82,.37)));
	float ao=.54+.38*key+.075*n.z;
	ALBEDO=COLOR.rgb*.76;
	ROUGHNESS=.59;
	EMISSION=COLOR.rgb*ao*.21;
}
