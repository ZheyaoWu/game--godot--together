shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float day;
uniform float gold;
uniform float rain;
uniform vec3 star;
uniform bool inland=false;
uniform bool metro=false;
uniform float cloud_seed=0.;
uniform bool water=false;
uniform bool quiet=false;
uniform float swell;
uniform vec4 fleet[3];
varying vec3 world;
uniform float ocean_center=-1075.;
varying vec2 shore_pos;
varying vec3 eye;
float hash(vec2 v){return fract(sin(dot(v,vec2(61.91,22.41)))*12451.43);}

// Integer lattice keys keep adjacent cloud cells continuous even with fast math.
float cloud_hash(ivec2 id){
	uint h=uint(id.x)*1597334677u+uint(id.y)*3812015801u;
	h=(h^(h>>16u))*2246822519u;
	return float(h^(h>>13u))*(1./4294967296.);
}
float cloud_noise(vec2 p){
	ivec2 i=ivec2(floor(p));
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	float a=mix(cloud_hash(i),cloud_hash(i+ivec2(1,0)),f.x);
	float b=mix(cloud_hash(i+ivec2(0,1)),cloud_hash(i+ivec2(1)),f.x);
	return mix(a,b,f.y);
}
float billow(vec2 q){
	float body=cloud_noise(q)*.54+cloud_noise(q*2.03)*.26+cloud_noise(q*4.07)*.13+cloud_noise(q*8.13)*.07;
	return body+.043*cloud_noise(q*17.);
}
void vertex(){
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	shore_pos=VERTEX.xz+vec2(0.,ocean_center);
	if(water){
		VERTEX.y+=.72*sin(dot(shore_pos,vec2(.024,.049))+swell)+.35*sin(dot(shore_pos,vec2(-.058,.034))+1.5*swell);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 d=normalize(world-CAMERA_POSITION_WORLD);
	vec3 horizon=mix(vec3(.053,.095,.22),vec3(.85,.895,.925),day);
	horizon=mix(horizon,vec3(1.,.51,.24),gold);
	if(inland){horizon=mix(horizon,vec3(.074,.067,.149),.55*(1.-day)*(1.-gold));}
	vec3 high=mix(vec3(.005,.012,.06),vec3(.084,.256,.52),day);
	high=mix(high,vec3(.39,.29,.53),gold);
	vec3 sky=mix(horizon,high,(1.-exp(-max(0.,d.y+.012)*5.8)));
	if(metro) sky=mix(sky,mix(vec3(.17,.086,.29),vec3(.006,.018,.078),smoothstep(-.03,.23,d.y)),(1.-day)*(1.-gold));
	float dist=length(d-star);
	float sun=1.-smoothstep(.008,.0105,dist);
	float halo=exp(-dist*6.)*.32+exp(-dist*31.)*.57+exp(-dist*102.)*2.6;
	vec2 stars=d.xy/(.8+abs(d.z))*235.;
	float sparkle=(1.-smoothstep(.015,.19,length(fract(stars)-.5)))*step(.985,hash(floor(stars)));
	sky+=vec3(sparkle*(1.-day)*smoothstep(.01,.17,d.y));
	sky+=mix(vec3(.14,.19,.38),vec3(.58,.39,.12),day)*halo;
	sky=mix(sky,mix(vec3(.92,.94,1.),vec3(7.,5.3,3.75),day),sun);
	if(!water && d.y>-.04){
		vec2 q=d.xz/(max(d.y,.0)+.17)*1.16+vec2(cloud_seed+TIME*.009,2.);
		q=mat2(vec2(.78,.63),vec2(-.63,.78))*q;
		q+=.34*vec2(billow(q*1.83),billow(q*1.61+26.));
		float cloud=billow(q)+.019*cloud_noise(q*36.);
		float rim=smoothstep(-.06,.06,cloud-billow(q+vec2(.045,.065)));
		vec3 cotton=mix(vec3(.24,.332,.43),vec3(1.36,1.29,1.18),rim*.62+.38*smoothstep(.5,.67,cloud));
		cotton=mix(cotton,vec3(1.,.51,.29),gold*.64)*mix(vec3(.067,.085,.157),vec3(1.),day);
		float cover=smoothstep(.44-.09*rain,.69-.085*rain,cloud)*smoothstep(.01,.135,d.y);
		sky=mix(sky,cotton,cover*(1.-.71*sun));
		float wisp=billow(q*vec2(2.,8.)+17.8);
		sky+=vec3(.24,.225,.211)*smoothstep(.48,.75,wisp)*day*smoothstep(.04,.26,d.y);
		sky+=vec3(1.,.77,.43)*.52*exp(-dist*16.)*(day+gold);
	}
	vec3 sea=mix(vec3(.009,.031,.085),vec3(.027,.201,.33),day);
	if(!inland && (water || d.y<-.009)){
		vec2 q=d.xz*(eye.y+57.)/max(.005,-d.y);
		if(water){q=shore_pos-eye.xz+vec2(0.,-ocean_center);}
		float range_m=length(q);
		float nearest=1.-smoothstep(148.,520.,range_m);
		// Only the hull-scale swells displace vertices. The smaller waves
		// travel in a continuous, shore-relative field even across triangles.
		vec2 p=water?shore_pos:q+eye.xz;
		float t=TIME*.63;
		float pixel=length(fwidth(p));
		vec2 drift=vec2(.017,.046)*t;
		float basin=cloud_noise(p*.0093+drift);
		vec2 wind=mat2(vec2(.932,-.362),vec2(.362,.932))*p;
		float deep=.61*basin+.39*cloud_noise(wind*.021-drift*1.31+basin);
		vec2 phase=vec2(dot(p,vec2(.024,.049))+swell,dot(p,vec2(-.058,.034))+1.5*swell);
		vec2 slope=cos(phase)*vec2(.72,.35);
		float tilt=dot(slope,vec2(.049,.034));
		float roll=sin(dot(wind,vec2(.052,.304))+deep*8.+t*2.);
		float curl=sin(dot(p,vec2(-.089,.17))+t*1.54+3.6*basin);
		vec2 bend=vec2(roll,curl)*.31+deep*3.;
		float fine=cloud_noise(wind*vec2(.082,.471)+vec2(.36*t,t)+bend);
		float cross_wave=cloud_noise(p*vec2(.54,1.26)+vec2(-t,1.5*t)+fine*1.65+bend);
		float chop=cloud_noise(wind*vec2(1.4,3.1)+vec2(.91*t,2.7*t)+roll);
		// Filter each band before thresholding glints. Distant waves retain
		// their mean brightness without subpixel pinpricks.
		float detail=1.-smoothstep(.08,.55,pixel);
		cross_wave=mix(.5,cross_wave,1.-smoothstep(.32,1.66,pixel));
		fine=mix(.5,fine,1.-smoothstep(.88,4.2,pixel));
		float crest=.5+.075*roll+.048*curl+.45*(fine-.5)+.48*(cross_wave-.5)+detail*(chop-.5)*.4+tilt*.87;
		float ripple=1.-smoothstep(250.,1400.,range_m);
		float path=exp(-pow(abs(d.x-star.x)*10./(1.+1.7*abs(d.y)),2.));
		sea+=vec3(.008,.115,.086)*nearest*(.53+deep*.74)*(.1+.9*day);
		sea=mix(sea,vec3(.27,.192,.207),gold*.56);
		sea*=.94+(.29*deep-.08+.64*(crest-.5)+.17*(cross_wave-.5)+tilt*1.3)*ripple;
		sea=mix(sea,horizon,.43*(1.-smoothstep(.0,.075,-d.y)));
		if(quiet){sea*=.62; ripple*=.22; path*=.24;}
		sea+=mix(vec3(.29,.44,.72),mix(vec3(1.,.85,.58),vec3(1.,.53,.15),gold),day)*path*(.06+.31*gold+.84*smoothstep(.57,.88,crest)*ripple) * (.3+.7*ripple);
		sea+=vec3(.66,.94,1.)*(.12+.83*day)*smoothstep(.71,.965,crest)*ripple*(.26+.7*path+.16*detail);
		if(water){
			for(int i=0;i<3;i++){
				vec4 boat=fleet[i];
				vec2 delta=shore_pos-boat.xy;
				if(dot(delta,delta)<24000.){
					vec2 bow=vec2(cos(boat.z),-sin(boat.z));
					float x=dot(delta,bow)/max(boat.w,.1);
					float y=abs(dot(delta,vec2(-bow.y,bow.x)))/max(boat.w,.1);
					float edge=(1.-smoothstep(.05,.58,abs(y-1.14+pow(max(x,0.)*.29,3.)-.19*max(-x-1.,0.)+.27*(fine-.5))));
					float bank=smoothstep(-10.,-2.,x)*(1.-smoothstep(3.,3.8,x));
					sea*=1.-.34*bank*(1.-smoothstep(.9,2.6,y));
					sea+=vec3(.53,.71,.72)*bank*edge*(.24+.76*fine)*day;
				}
			}
			float surf=(shore_pos.y+147.-9.*sin(shore_pos.x*.047)-3.*sin(shore_pos.x*.107))*.17+sin(t*1.4+deep*2.);
			float inlet=1.-smoothstep(0.,7.,abs(surf));
			sea=mix(sea,vec3(.071,.58,.53),inlet*.32*day);
			float lace=abs(sin(3.1*surf+fine*4.-t*2.));
			sea+=vec3(.52,.75,.68)*inlet*inlet*(1.-smoothstep(.1,.36,lace))*smoothstep(.4,.8,fine)*day;
		}
		sky=mix(sky,sea,smoothstep(.009,.016,-d.y));
	}
	ALBEDO=mix(sky,vec3(dot(sky,vec3(.23,.62,.15)))*vec3(.54,.73,.92),rain*.76);
}
