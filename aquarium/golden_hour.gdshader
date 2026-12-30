shader_type sky;
float h(vec2 p){return fract(sin(dot(p,vec2(17.321,71.47)))*4321.72);}
float cloud(vec2 p){
 vec2 c=floor(p),t=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(h(c),h(c+vec2(1,0)),t.x),mix(h(c+vec2(0,1)),h(c+1.),t.x),t.y);
}
void sky(){
 vec3 d=EYEDIR;
 float y=max(0.,d.y);
 vec3 s=normalize(vec3(.49,.248,-.93));
 float r=length(d-s);
 vec3 c=mix(vec3(.98,.42,.172),vec3(.076,.313,.656),smoothstep(.0,.49,y));
 c+=vec3(.32,.337,.35)*exp(-pow((y-.179)*6.9,2.));
 vec2 p=d.xz/(.06+y)*vec2(.88,1.65);
 float a=cloud(p)*.55+cloud(p*2.9)*.26+cloud(p*6.7)*.13+cloud(p*18.)*.06;
 float w=smoothstep(.556,.69,a)*smoothstep(.04,.21,y);
 c=mix(c,mix(vec3(1.72,1.13,.72),vec3(.87,.68,.64),smoothstep(.53,.83,a)),w);
 c+=vec3(1.,.48,.15)*(.26*exp(-r*3.)+.64*exp(-r*11.)+2.8*(1.-smoothstep(.021,.056,r)));
 COLOR=c;
}
