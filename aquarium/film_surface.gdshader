shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 light_tint=vec3(1.);
uniform vec4 bites[16];
uniform int bite_count=0;
varying vec3 point;
void vertex(){ point=VERTEX; }
void fragment(){
	ALBEDO=COLOR.rgb*light_tint;
	ALPHA=COLOR.a;
	if((point.z>1.45 || abs(point.x)>4.1) && COLOR.a<.24){
		vec3 g=fract(point*vec3(913.4,739.1,682.3));
		g+=dot(g,g.yzx+21.17);
		float fleck=fract((g.x+g.y)*g.z);
		ALPHA*=.57+1.56*fleck;
		for(int i=0;i<bite_count;i++){
			float r=distance(point,bites[i].xyz)/bites[i].w;
			ALPHA*=smoothstep(.51,1.,r);
		}
	}
}
