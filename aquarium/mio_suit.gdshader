shader_type spatial;
#include "shore_noise.gdshaderinc"
// UV and UV2 store rest position and distance down the sleeve. Trim follows the fabric.
float band(float d,float width){
	float blur=max(fwidth(d)*.65,.00045);
	return 1.-smoothstep(width-blur,width+blur,abs(d));
}
void fragment(){
	float x=abs(UV.x);
	float y=UV.y;
	float z=UV2.x;
	float a=UV2.y;
	float arm=smoothstep(.175,.224,x);
	float chest=smoothstep(.931,.95,y);
	float front=1.-smoothstep(-.038,.018,z);
	float panel=x-.109-.12*(y-1.24)-.041*pow((y-1.18)*5.,2.);
	vec3 deep=vec3(.013,.034,.052);
	vec3 teal=vec3(.017,.137,.135);
	vec3 pale=vec3(.51,.77,.68);
	vec3 metal=vec3(.73,.43,.146);
	vec3 cloth=mix(deep,teal,chest);
	cloth=mix(cloth,vec3(.012,.067,.079),smoothstep(-.006,.006,panel)*chest*(1.-arm));
	cloth=mix(cloth,teal*(1.-.55*smoothstep(.07,.51,a)),arm);
	float edge=band(panel,.0018)*chest*(1.-arm);
	cloth=mix(cloth,pale,edge*.69);
	float slash=y-1.247-.123*min(x,.179);
	cloth=mix(cloth,pale,.89*band(slash,.006)*smoothstep(.022,.091,x));
	cloth=mix(cloth,metal,.9*band(slash+.013,.0017)*smoothstep(.105,.16,x));
	float trim=abs(z)-.027;
	cloth=mix(cloth,vec3(.011,.042,.052),arm*smoothstep(.14,.3,a)*smoothstep(.0,.009,trim));
	float leg=1.-smoothstep(.912,.926,y);
	float side=x-.157-.076*(y-.57);
	cloth=mix(cloth,vec3(.018,.068,.079),leg*smoothstep(-.01,.01,side));
	cloth=mix(cloth,teal,leg*band(side,.0028)*.83);
	float pocket=band(y-1.036-.68*(x-.046),.004)*smoothstep(.041,.055,x)*(1.-smoothstep(.113,.131,x));
	float zip=band(x,.009)*chest;
	cloth=mix(cloth,vec3(.006,.016,.019),front*max(zip,pocket));
	float stitch=1.-smoothstep(.00045,.0024,fwidth(y));
	cloth+=metal*front*zip*band(x,.003)*(.36+.19*stitch*sin(1390.*y+sign(UV.x)*1.81));
	vec2 coord=vec2(UV.x+.62*z,y+.28*z);
	float weave=field(coord*570.);
	ALBEDO=cloth*(.954+.075*field(coord*38.)+.065*stitch*(weave-.5));
	ROUGHNESS=.73+.09*weave;
	SPECULAR=.24;
	RIM=.105;
	RIM_TINT=.76;
}
