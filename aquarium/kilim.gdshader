shader_type spatial;
render_mode cull_disabled;
uniform vec3 wool:source_color;
uniform vec3 border:source_color;
uniform bool oval;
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
	ROUGHNESS=.91;
	SPECULAR=.14;
}
