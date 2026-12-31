shader_type spatial;
render_mode cull_disabled, specular_disabled;
instance uniform bool studio = false;
instance uniform bool still = false;

void vertex() {
	float cycle = mod(TIME+1.1, 8.7);
	cycle = cycle>3.77 ? cycle-3.77 : cycle;
	float blink = still ? 0.0 : smoothstep(0.0,0.079,cycle)*(1.0-smoothstep(0.089,0.205,cycle));
	if (UV.y > 0.0) {
		float u = clamp((abs(VERTEX.x)-0.0154)/0.0396,0.0,1.0);
		float seam = 1.549+0.0035*u-0.0041*sin(PI*u);
		if (UV.y < 0.9) VERTEX.y -= blink*UV.y*0.013;
		else VERTEX.y = mix(VERTEX.y,seam,blink*0.971);
	}
	if (UV.x > 0.5 && UV.x < 1.5) {
		float ends = 1.0-smoothstep(1.41,1.53,VERTEX.y);
		VERTEX.x += ends*0.0027*sin(TIME*2.2+VERTEX.z*23.0+VERTEX.x*7.0);
	}
}

void fragment() {
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL*(FRONT_FACING ? 1.0 : -1.0);
	float lit = dot(n,normalize(vec3(-0.46,0.76,-0.59)));
	float light = smoothstep(-0.15,0.18,lit);
	vec3 tint=COLOR.rgb;
	if (UV.x < 0.5) {
		tint *= mix(vec3(0.81,0.66,0.67),vec3(1.0,0.99,0.99),light);
	} else if (UV.x < 1.5) {
		float edge = pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
		tint *= 0.74+light*0.45+0.18*max(lit,0.0);
		tint += vec3(0.067,0.046,0.047)*edge*light;
	}
	ALBEDO=studio ? vec3(0.0) : tint;
	ROUGHNESS=0.92;
	EMISSION=tint*(studio ? 1.0 : 0.027);
}
