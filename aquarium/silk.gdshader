shader_type spatial;
render_mode cull_disabled;
#define FIN
#include "swim.gdshaderinc"
void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a;
	ROUGHNESS=.52;
}
