shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform bool deep_body;
uniform int section;
uniform vec4 base:source_color;
uniform float phase;
uniform float power;
uniform float steering;
uniform float fold;
uniform float radiance=1.;
uniform vec4 key_light;
uniform vec3 key_rgb;
uniform bool distant_key;
uniform int stream_tint;
varying vec3 p;
void vertex(){
 p=VERTEX;
 float r=max(0.,.22-p.x+(section==1?.59:0.));
 VERTEX.z+=r*r*(power*.122*sin(phase-r*3.7)-.18*steering);
}
void fragment(){
 float y=UV.x;
 float silver=1.-smoothstep(-.65,1.,y);
 vec3 c=mix(base.rgb*.26,vec3(.84,.85,.73),silver);
 if(!deep_body) c=mix(vec3(.046,.12,.14),vec3(.74,.84,.89),1.-smoothstep(.14,.8,y));
 vec2 q=p.xy*vec2(25.,34.);
 q.x+=floor(q.y)*.5;
 vec2 a=fract(q)-.5;
 float edge=smoothstep(.29,.41,a.x+a.y*a.y*.64)*(1.-smoothstep(.24,.98,length(fwidth(q))));
 float line=1.-smoothstep(.006,.013,abs(p.y+.036*cos(p.x*4.)));
 float ray=pow(.5+.5*cos(UV.y*94.),6.);
 ALBEDO=section==0?c*(1.-.31*edge-.18*line):base.rgb*(.44+.5*ray);
 ALPHA=section==0?1.:.49+.34*ray;
 ROUGHNESS=.4;
 EMISSION=ALBEDO*(.15+.38*radiance*pow(max(0.,dot(NORMAL,VIEW)),7.));
}
