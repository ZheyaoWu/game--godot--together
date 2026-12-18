shader_type spatial;
render_mode unshaded;
#include "vista.gdshaderinc"
varying vec2 coord;
void vertex(){coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;}
void fragment(){ALBEDO=landscape(coord);}
