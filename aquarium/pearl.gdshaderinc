// key_light.xyz is either a world point or the direction toward the sun.
// The two colours describe the ends of a species-specific structural reflection.
uniform vec4 key_light=vec4(-2.,5.,3.,1.);
uniform bool distant_key=false;
uniform vec3 key_rgb=vec3(1.);
uniform float radiance=1.;
vec3 pearl_flash(vec2 uv,vec3 n,vec3 eye,vec3 view_pos,mat4 camera,
		vec3 frontal,vec3 oblique,float mask,float sparkle){
	vec3 l=(camera*vec4(key_light.xyz,distant_key?0.:1.)).xyz;
	if(!distant_key) l-=view_pos;
	float gain=key_light.w/(1.+(distant_key?0.:.021*dot(l,l)));
	l*=inversesqrt(max(.00001,dot(l,l)));
	vec3 h=eye+l;
	h*=inversesqrt(max(.00001,dot(h,h)));
	float nl=dot(n,l);
	float nv=clamp(dot(n,eye),0.,1.);
	float nh=clamp(dot(n,h),0.,1.);
	// Keep the scale pattern fixed to the skin, blending to its area average at distance.
	vec2 grid=uv*vec2(25.,34.);
	float detail=1.-smoothstep(.34,1.14,length(fwidth(grid)));
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 cell=fract(grid)-.5;
	vec2 id=floor(grid);
	float seed=fract(sin(dot(id,vec2(19.37,53.61)))*3714.63);
	float arc=1.-smoothstep(.012,.145,abs(cell.x+.3-.79*cell.y*cell.y));
	float grain=(seed-.5)*detail;
	float facet=clamp(nh+(.16*grain+.055*cell.y*detail)*sqrt(max(0.,1.-nh*nh)),0.,1.);
	float lit=smoothstep(-.08,.71,nl);
	float falloff=smoothstep(-.26,.15,nl)*smoothstep(.0,.29,nv);
	float slope=.82*(1.-nv)+.32*(1.-max(0.,nl))+.2*(1.-dot(h,eye));
	float shift=smoothstep(.02,.44,slope+.16*grain+.068*sin(8.*uv.x+17.*uv.y));
	vec3 spectral=mix(frontal,oblique,shift);
	float crest=mix(.125,arc,detail);
	float scales=pow(facet,46.)*(.13+.67*crest+.39*grain);
	float sheet=(.19+.53*lit+.81*pow(facet,9.))*(1.+.36*grain+.28*crest);
	vec3 shine=mix(vec3(.78,.9,1.),spectral,.36)*max(0.,scales)*sparkle;
	vec3 band=spectral*mask*radiance*(sheet+max(0.,scales)*.56);
	// Broad nacre underneath a narrow, view-dependent flash. No light, no halo.
	float gleam=pow(facet,24.)*(.32+.68*crest)*smoothstep(.32,.82,lit);
	vec3 fire=mix(spectral,vec3(.73,.98,1.),.33)*gleam*(.68*mask+.31*sparkle);
	return gain*falloff*key_rgb*(shine+band+fire*radiance);
}

vec3 lacquer(vec3 lacquer_tint,vec2 uv,vec3 n,vec3 eye,float y,float zone){
	vec2 cells=uv*vec2(29.,36.);
	cells+=.072*sin(uv.yx*51.+uv*23.);
	cells.x+=.5*mod(floor(cells.y),2.);
	vec2 f=fract(cells)-.5;
	float arc=f.x+.38-f.y*f.y;
	float border=smoothstep(.0,.095,abs(arc));
	float ridge=1.-smoothstep(.02,.09,abs(arc-.11));
	float aa=1.-smoothstep(.4,1.1,length(fwidth(uv)*vec2(23.,29.)));
	float edge=abs(dot(n,eye));
	float roundness=.55+.45*pow(edge,1.4);
	vec3 c=lacquer_tint*roundness*(1.-zone*.21*aa*(1.-border));
	c+=vec3(.023,.043,.065)*zone*aa*ridge*(1.-smoothstep(.27,.96,abs(y)));
	float scale_seed=fract(sin(dot(floor(cells),vec2(42.,17.)))*3125.);
	c*=1.+aa*zone*(.23*(scale_seed-.5)+.076*f.x);
	c+=vec3(.057,.11,.13)*zone*pow(max(0.,1.-abs(y-.57)),15.);
	return c;
}
