shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://lane.gdshaderinc"
uniform float day;
uniform float rain;
uniform float gold;
uniform float quiet;
varying vec2 along;
void vertex(){
 vec3 n=NORMAL;
 along=VERTEX.xz;
 on_road(VERTEX,n,INSTANCE_CUSTOM,1.,TIME);
}
void fragment(){
 float s=abs(along.x)-.98;
 float w=abs(abs(along.y)-.329);
 float front=step(0.,along.x);
 float shape=smoothstep(.0,.29,s)*(1.-smoothstep(.23,1.26+front,s));
 float beam=exp(-w*w/(.012+.061*max(0.,s)));
 ALBEDO=mix(vec3(.81,.038,.007),vec3(1.,.87,.57),front);
 ALPHA=(.12+.17*front+.19*rain)*beam*shape*(1.-smoothstep(.03,.83,day-gold*.3))*(1.-.41*quiet);
}
