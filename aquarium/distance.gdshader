shader_type spatial;
render_mode unshaded;
uniform float day;
uniform float gold;
uniform float rain;
uniform float metre = 6.8;
varying vec3 normal_world;
void vertex(){
	normal_world=normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	float range_m=length(VERTEX)/metre;
	float sun=max(0.,dot(normalize(normal_world),normalize(vec3(.51,.73,.55))));
	vec3 rock=COLOR.rgb*(.43+sun*.82+normal_world.y*.12);
	vec3 lit=rock*mix(vec3(.08,.13,.25),vec3(1.),day);
	lit*=mix(vec3(1.),vec3(1.32,.76,.48),gold);
	vec3 haze=mix(vec3(.037,.069,.145),vec3(.57,.76,.91),day);
	haze=mix(haze,vec3(.88,.48,.25),gold);
	float air=1.-exp(-pow(range_m*(.0037+rain*.003),1.67));
	ALBEDO=mix(lit,haze,air)*(1.-.38*rain);
}
