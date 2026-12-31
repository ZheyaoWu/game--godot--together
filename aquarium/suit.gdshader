shader_type spatial;
render_mode cull_disabled;
uniform vec4 dye:source_color;
uniform bool boot;
void fragment(){
	vec2 grid=UV*vec2(185.,117.);
	float resolve=1.-smoothstep(.35,1.,length(fwidth(grid)));
	float twill=sin(6.283*(grid.x+grid.y))*.083+cos(3.14159*grid.y)*.061;
	float seam=min(abs(UV.x-.25),abs(UV.x-.75));
	float stitch=(1.-smoothstep(.002,.006,abs(seam-.014)))*smoothstep(.07,.43,sin(UV.y*162.));
	float creases=sin(38.*UV.y+3.*sin(12.56*UV.x))*pow(abs(UV.y*2.-1.),2.);
	float finish=.94+resolve*twill+.13*creases;
	finish*=.68+.32*smoothstep(.0,.014,seam);
	float grain=fract(sin(dot(floor(grid*2.),vec2(12.29,18.71)))*1783.);
	float wear=exp(-abs(seam-.01)*129.)+.76*exp(-abs(UV.y-.095)*92.);
	vec3 cloth=mix(dye.rgb,vec3(dot(dye.rgb,vec3(.29,.64,.07))),.21);
	ALBEDO=cloth*(.72+.16*resolve*grain)*finish+.037*stitch+.018*wear;
	ALBEDO*=.74+.26*smoothstep(.02,.19,min(UV.y,1.-UV.y));
	ROUGHNESS=boot?.73:.89; SPECULAR=.14;
	RIM=boot?.07:.21;
	RIM_TINT=.83;
}
