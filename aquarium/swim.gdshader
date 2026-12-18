shader_type spatial;
render_mode cull_disabled;
#include "swim.gdshaderinc"
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.65;
}
