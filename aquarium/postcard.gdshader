shader_type canvas_item;
#include "vista.gdshaderinc"
void fragment(){
	vec3 c=landscape(vec2((UV.x-.5)*16.,6.6-UV.y*7.));
	COLOR=vec4(pow(max(c,vec3(0.)),vec3(.455)),1.);
}
