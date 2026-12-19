// View-space half vector and staggered scale facets. Pigment only emits along marked bands.
uniform vec4 key_light=vec4(-2.,5.,3.,1.);
uniform float radiance=1.;
vec3 pearl_flash(vec2 uv,vec3 n,vec3 eye,vec3 view_pos,mat4 camera,vec3 tint,float mask,float sparkle){
	n=faceforward(n,-eye,n);
	vec3 l=(camera*vec4(key_light.xyz,1.)).xyz-view_pos;
	float gain=key_light.w/(1.+.027*dot(l,l));
	vec3 h=normalize(eye+normalize(l));
	vec2 tile=uv*vec2(24.,32.);
	tile.x+=.5*mod(floor(tile.y),2.);
	float hash=fract(sin(dot(floor(tile),vec2(77.3,49.7)))*5531.);
	vec2 cell=fract(tile)-.5;
	float edge=1.-smoothstep(.018,.16,abs(cell.x+.33-cell.y*cell.y));
	float aa=1.-smoothstep(.52,1.5,length(fwidth(uv)*vec2(24.,32.)));
	edge=mix(.12,edge,aa);
	cell*=aa;
	hash=mix(.48,hash,aa);
	float facing=max(0.,dot(normalize(n+vec3(cell*.21,0.)+vec3(.18,.14,0.)*(hash-.5)),h));
	float incidence=max(0.,dot(n,normalize(l)));
	vec3 hue=mix(vec3(.28,.72,1.),vec3(1.,.86,.57),smoothstep(.54,1.,facing+.1*hash));
	float scale=pow(facing,31.)*(.045+edge*.45+hash*hash*.42);
	float band=pow(max(0.,dot(n,h)),12.);
	vec3 shine=hue*(scale+.09*band)*sparkle;
	float angular=.5+.5*cos(9.*dot(h,n)-4.*uv.x+3.*h.x);
	float excitation=.09+incidence*(.54+angular*1.15)+.53*band;
	// Preserve the integrated brightness of fine scales as they fall below one pixel.
	float flank=1.-smoothstep(.08,.41,uv.x);
	float grazing=pow(1.-clamp(dot(n,eye),0.,1.),2.);
	vec3 foil=mix(vec3(.22,.54,.74),vec3(.79,.91,.82),angular);
	float small=(1.-aa)*sparkle;
	vec3 bounce=tint*(.10+.14*small)+foil*(.033+.064*grazing)*sparkle;
	shine+=foil*small*flank*(.05+.16*band);
	return bounce+gain*(shine+max(0.,radiance)*mask*excitation*(tint+.025*hue));
}

vec3 lacquer(vec3 lacquer_tint,vec2 uv,vec3 n,vec3 eye,float y,float zone){
	vec2 cells=uv*vec2(23.,29.);
	cells.x+=.5*mod(floor(cells.y),2.);
	vec2 f=fract(cells)-.5;
	float arc=f.x+.38-f.y*f.y;
	float border=smoothstep(.0,.095,abs(arc));
	float ridge=1.-smoothstep(.02,.09,abs(arc-.11));
	float aa=1.-smoothstep(.4,1.1,length(fwidth(uv)*vec2(23.,29.)));
	float edge=abs(dot(n,eye));
	float roundness=.55+.45*pow(edge,1.4);
	vec3 c=lacquer_tint*roundness*(1.-zone*.29*aa*(1.-border));
	c+=vec3(.052,.095,.124)*zone*aa*ridge*(1.-smoothstep(.27,.96,abs(y)));
	c+=vec3(.08,.14,.16)*zone*pow(max(0.,1.-abs(y-.57)),15.);
	return c;
}
