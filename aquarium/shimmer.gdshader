shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "ripple_field.gdshaderinc"
uniform float fill=1.;
uniform float sun=1.;
uniform bool mirror_on=false;
uniform sampler2D reflection:filter_linear,repeat_disable;
varying vec2 p;
varying vec2 slope;
varying vec3 lamp_reflection;
void vertex(){
	p=VERTEX.xz;
	float edge=min(4.16-abs(p.x),1.48-abs(p.y));
	float h=surface_height(p,TIME);
	slope=vec2(surface_height(p+vec2(.024,0.),TIME)-h,surface_height(p+vec2(0.,.024),TIME)-h)/.024;
	slope*=smoothstep(0.,.073,edge);
	VERTEX.y+=h*smoothstep(0.,.072,edge)+.014*exp(-42.*edge);
	NORMAL=normalize(vec3(-slope.x,1.,-slope.y));
	// Reflect the incident ray from the deformed local surface towards the strip.
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	vec3 ray=reflect(normalize(VERTEX-eye),NORMAL);
	float dist=(led_start.y-water_y-VERTEX.y)/max(ray.y,.001);
	vec2 strip=led_end.xz-led_start.xz;
	vec2 v=p+ray.xz*dist-led_start.xz;
	float gap=length(v-strip*clamp(dot(v,strip)/max(.00001,dot(strip,strip)),0.,1.));
	lamp_reflection=lamp_rgb*exp(-gap*5.)*smoothstep(0.,.08,ray.y);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float t=TIME*.82;
	vec2 small=vec2(sin(dot(p,vec2(24.,11.))-t*4.5+sin(p.y*9.+t)),cos(dot(p,vec2(-8.,32.))+t*5.7+sin(p.x*12.-t)));
	float detail=1.-smoothstep(.026,.094,length(fwidth(p)));
	n=normalize(n+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(small.x,0.,small.y)*(.009+.014*min(1.,flow))*detail);
	float fresnel=.021+.979*pow(1.-clamp(abs(dot(n,VIEW)),0.,1.),5.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float window=smoothstep(-.02,.36,ray.y);
	vec3 reflected=mix(vec3(.055,.126,.125),vec3(.37,.58,.69),window)*sun;
	if(mirror_on){
		vec2 uv=SCREEN_UV+vec2(slope.x,-slope.y)*.17;
		reflected=texture(reflection,vec2(uv.x,1.-uv.y)).rgb*vec3(.89,.975,1.);
	}
	float rim=exp(-51.*max(0.,min(4.16-abs(p.x),1.48-abs(p.y))));
	float sun_glint=pow(max(0.,dot(ray,normalize(vec3(-.38,.83,-.42)))),190.);
	float glint=exp(-abs(ray.y-.16)*19.)*.12+.72*sun_glint;
	float band=exp(-abs(ray.y-.34)*28.)*smoothstep(.12,.51,-ray.z);
	reflected+=sun*vec3(.41,.48,.59)*band;
	ALBEDO=reflected+sun*(glint+.31*rim)*vec3(.87,.96,1.)+lamp_reflection;
	ALPHA=fill*clamp(mirror_on ? .33+.58*fresnel : .035+.47*fresnel+.29*rim+.39*glint+.15*lamp_reflection.g+.086*band,0.,.95);
}
