shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float band=p.y*.92+p.x*.27+sin(p.z*1.14+p.x*.52)*.094;
	float line=sin(band*11.+.34*sin(p.x*6.));
	float grain=sin(p.z*16.+band*64.)*sin(p.x*32.-p.y*44.);
	float wet=1.-smoothstep(-56.9,-55.2,p.y);
	ALBEDO=COLOR.rgb*(.87+.068*line+.06*grain)*(1.-.24*wet);
	ROUGHNESS=.84-.52*wet;
}
