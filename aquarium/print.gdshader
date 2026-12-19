shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float exposure=0.;
uniform float contrast=1.;
uniform float shadow=0.;
uniform float warmth=0.;
uniform float saturation=1.;
uniform float haze=0.;
void fragment(){
	vec3 c=textureLod(frame,SCREEN_UV,0.).rgb;
	float l=dot(c,vec3(.2126,.7152,.0722));
	if(haze>.001){
		vec3 mist=textureLod(frame,SCREEN_UV,3.3).rgb;
		c=mix(c,mist,haze*.19)+haze*max(mist-.28,vec3(0.))*.55;
	}
	c=mix(vec3(l),c,saturation);
	c*=exp2(exposure)*vec3(1.+.18*warmth,1.+.015*warmth,1.-.21*warmth);
	c+=shadow*.25*(1.-smoothstep(.0,.64,l));
	c=(c-.42)*contrast+.42;
	COLOR=vec4(clamp(c,0.,1.),1.);
}
