shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float day;
uniform float quiet;
uniform float gold;
uniform float rain;
void fragment(){
 float t=1.-UV.y;
 float core=clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.);
 float fade=pow(1.-t,1.7)*smoothstep(0.,.04,t);
 ALBEDO=vec3(.43,.74,1.);
 ALPHA=fade*core*(.29+.16*rain)*(1.-.58*quiet)*(1.-smoothstep(.05,.53,day));
}
