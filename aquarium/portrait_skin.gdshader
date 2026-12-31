shader_type spatial;
render_mode cull_disabled, specular_disabled;
instance uniform bool studio = false;
instance uniform bool still = false;

instance uniform bool throat = false;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	if (UV.y > 1.5 && !still) {
		// Shift the cornea inside its fixed rim. Keep the lid seam in place.
		float gaze=mod(TIME,7.6);
		float left=smoothstep(1.23,1.43,gaze)-smoothstep(2.22,2.51,gaze);
		float right=smoothstep(5.63,5.82,gaze)-smoothstep(6.32,6.61,gaze);
		float inset=clamp((abs(VERTEX.x)-.01593)/.05253,0.,1.);
		VERTEX.x+=sin(PI*inset)*(.0023*left-.0019*right);
	}
	float cycle = mod(TIME+1.1, 8.7);
	cycle = cycle>3.77 ? cycle-3.77 : cycle;
	float blink = still ? 0.0 : smoothstep(0.0,0.079,cycle)*(1.0-smoothstep(0.089,0.205,cycle));
	if (!throat && UV.y > 0.0) {
		float u = clamp((abs(VERTEX.x)-0.0164)/0.04788,0.0,1.0);
		float seam = 1.5403+0.006*u-0.0041*sin(PI*u);
		if (UV.y < 0.9) VERTEX.y -= blink*UV.y*0.013;
		else VERTEX.y = mix(VERTEX.y,seam,blink*0.971);
	}
	if (!throat && !still && UV.x > 0.5 && UV.x < 1.5) {
		float ends = 1.0-smoothstep(1.395,1.53,VERTEX.y);
		VERTEX.x += ends*0.0027*sin(TIME*2.2+VERTEX.z*23.0+VERTEX.x*7.0);
	}
}

void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL*(FRONT_FACING ? 1.0 : -1.0);
	float lit = dot(n,normalize(vec3(-0.46,0.76,-0.59)));
	float light = smoothstep(-0.15,0.18,lit);
	vec3 tint=COLOR.rgb;
	if (throat) {
		float jaw = smoothstep(-.04,.025,local_pos.y-.32*local_pos.z);
		tint = mix(vec3(.995,.716,.625),vec3(.704,.353,.306),jaw);
		tint *= .89 + .11*light;
	} else if (UV.x < 0.5) {
		tint *= mix(vec3(0.89,0.735,0.741),vec3(1.0,0.99,0.99),light);
		tint *= mix(vec3(.73,.53,.58),vec3(1.),smoothstep(.0,.09,abs(dot(NORMAL,VIEW))));
	} else if (UV.x < 1.5) {
		float edge = pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
		tint *= 0.78+light*0.37+0.14*max(lit,0.0);
		tint += vec3(0.043,0.033,0.036)*edge*light;
		tint *= 1.-.43*smoothstep(.63,.965,edge);
	}
	ALBEDO=studio ? vec3(0.0) : tint;
	ROUGHNESS=0.92;
	EMISSION=tint*(studio ? 1.0 : 0.027);
}
