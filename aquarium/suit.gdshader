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
	ALBEDO=dye.rgb*finish+.08*stitch;
	ROUGHNESS=boot?.73:.89; SPECULAR=.14;
	RIM=boot?.07:.21;
	RIM_TINT=.83;
}
