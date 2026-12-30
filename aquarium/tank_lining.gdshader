shader_type spatial;
render_mode unshaded;
uniform int kind;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float p=wp.x+wp.z*.89+UV.y*.78;
 float caustic=sin(p*8.+TIME*.89+sin(3.14*p+TIME))+.71*cos(wp.z*13.+wp.x*3.-TIME*.76);
 float shine=pow(.5+.5*cos(p*4.+sin(caustic)),6.);
 vec3 tint=kind==0?vec3(.037,.41,.49):vec3(.063,.42,.32);
 if(kind==2){
  ALBEDO=mix(tint,vec3(.68,.97,.98),.21+.17*shine+.22*caustic);
  ALPHA=.4;
 }else{
  float pool=pow(sin(UV.x*3.14159)*.84+.16, .55);
  ALBEDO=mix(vec3(.008,.039,.056),tint,pow(1.-UV.y,1.8)*pool);
  ALBEDO+=vec3(.065,.128,.109)*shine*(1.-UV.y)*pool;
  ALPHA=1.;
 }
}
