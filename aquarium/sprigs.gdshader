shader_type spatial;
render_mode cull_disabled;
#include "shore_noise.gdshaderinc"
varying vec3 hue;
varying vec3 anchored;
varying float leaf;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	anchored=p;
	hue=INSTANCE_CUSTOM.rgb;
	leaf=INSTANCE_CUSTOM.a;
	if(leaf>.5){
		hue*=COLOR.rgb;
		float gust=sin(p.z*.43+TIME*.99)+.34*cos(.91*p.x+.4*p.y+TIME*1.63);
		float flex=.16+length(VERTEX)*.81;
		VERTEX.x+=flex*.038*gust;
		VERTEX.y+=flex*.012*sin(p.z*1.26+TIME*1.69);
		NORMAL=normalize(NORMAL*sign(.001+NORMAL.y)+vec3(0.,.26,0.));
	}
}
void fragment(){
	vec2 q=anchored.xz+anchored.y*vec2(.47,-.35);
	float shade=field(q*.64)+.47*field(q*2.3);
	if(leaf>.5){
		float aa=1.-smoothstep(.08,.37,length(fwidth(UV)));
		float ridge=1.-smoothstep(.016,.072,abs(UV.x));
		float branches=abs(fract(UV.y*7.-.86*abs(UV.x))-.5);
		float veins=(1.-smoothstep(.02,.13,branches))*smoothstep(.04,.52,UV.y);
		float rim=smoothstep(.62,.98,abs(UV.x));
		float open=smoothstep(.41,1.04,shade);
		ALBEDO=hue*(.44+.54*open+.13*UV.y+aa*(.24*ridge+.092*veins+.16*rim));
		ALBEDO*=mix(vec3(.82,.99,1.),vec3(1.16,1.05,.81),open);
		BACKLIGHT=hue*vec3(.27,.29,.126)*(.17+.89*open);
		NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
		SPECULAR=.12;
		ROUGHNESS=.68+.14*(1.-UV.y);
	}else{
		float groove=field(vec2(UV.x*51.+shade*3.,anchored.y*1.61));
		ALBEDO=hue*(.38+.51*groove+.26*shade);
		SPECULAR=.075;
		ROUGHNESS=.92;
	}
}
