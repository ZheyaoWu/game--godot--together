shader_type spatial;
render_mode cull_disabled;
uniform vec3 wool:source_color;
uniform vec3 border:source_color;
uniform bool oval;
uniform bool dining;
void fragment(){
	vec2 q=UV*2.-1.;
	float edge=oval?length(q):max(abs(q.x),abs(q.y));
	if(edge>.997) discard;
	float fw=min(.03,max(.002,fwidth(edge)));
	float rim=1.-smoothstep(.012,.014+fw,abs(edge-.94));
	float stitch=1.-smoothstep(.002,.004+fw,abs(edge-.889));
	vec2 thread=UV*vec2(186.,148.);
	float fade=1.-smoothstep(.18,.92,length(fwidth(thread)));
	float yarn=cos(6.283*thread.x)*sin(6.283*thread.y);
	float grain=sin(thread.x*.36+sin(thread.y*.07))*cos(thread.y*.8);
	ALBEDO=mix(wool,border,rim*.79+stitch*.65)*(.61+fade*.126*yarn+.041*grain);
	float selvedge=1.-smoothstep(.003,.006+fw,abs(edge-.972));
	float twill=cos(thread.x*3.14159+thread.y*1.57);
	ALBEDO*=1.-.26*selvedge+.06*fade*twill;
	if(dining){
		vec2 d=abs(q)*vec2(11.,7.8);
		float feet=length(abs(vec2(min(d.x,abs(d.x-6.)),abs(d.y-4.95)))-vec2(1.46,1.39));
		float under=length((d-vec2(5.,0.))*vec2(1.,.8));
		ALBEDO*=1.-.38*(1.-smoothstep(0.,.81,feet))-.49*(1.-smoothstep(1.2,3.6,under));
	}
	ROUGHNESS=.91;
	SPECULAR=.14;
}
