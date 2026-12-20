shader_type canvas_item;
uniform float weight;
uniform float shade;
void fragment(){
	vec2 p=UV-vec2(.5,.28);
	float beam=pow(.5+.5*sin(40.*UV.x/(UV.y+.83)+sin(UV.x*12.+TIME)),4.);
	vec3 sea=mix(vec3(.009,.14,.26),vec3(.32,.85,.92),clamp(1.-length(p)-UV.y*.26,0.,1.));
	sea+=beam*.092*(1.-UV.y);
	COLOR=vec4(mix(sea,vec3(.006,.045,.068),shade),max(weight,shade));
}