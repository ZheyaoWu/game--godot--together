shader_type spatial;
render_mode cull_disabled;
uniform int mode;
instance uniform bool still=false;
varying vec3 local_pos;
#include "shore_noise.gdshaderinc"
void vertex(){
	if(mode==3 && !still){
		float time=mod(TIME+1.1,4.91);
		float close=smoothstep(.0,.071,time)*(1.-smoothstep(.091,.206,time));
		VERTEX.yz+=UV2*close;
	}
	local_pos=VERTEX;
	// Compress the lower face around the eye line, sharing the warp with lids and hair.
	VERTEX.y+=.012*(1.-smoothstep(1.421,1.552,VERTEX.y));
}
void fragment(){
	vec3 n=normalize(NORMAL);
	ALBEDO=COLOR.rgb;
	vec2 q=vec2(.109*atan(local_pos.x,-local_pos.z+.0001),local_pos.y);
	if(mode==0 || mode==3){
		float detail=1.-smoothstep(.00051,.00153,length(fwidth(q)));
		float layer=1.-smoothstep(.0011,.0037,length(fwidth(q)));
		float pores=field(q*1060.+field(q*134.));
		float flush=field(q*69.)+.32*field(q*224.)-.66;
		float cheek=exp(-pow(abs(abs(local_pos.x)-.053)*27.,2.));
		float speckle=smoothstep(.77,.96,field(q*526.))*smoothstep(.3,.75,field(q*81.))*cheek;
		ALBEDO*=vec3(.99,.935,.918)+vec3(.063,.129,.124)*flush+(.063*(pores-.5))*detail-.074*speckle*layer;
		float film=exp(-55.*abs(local_pos.x))*smoothstep(1.47,1.53,local_pos.y);
		float lip=exp(-pow(abs(local_pos.y-1.486)*172.,2.)-pow(abs(local_pos.x)*44.,4.))*step(local_pos.z,-.09);
		ALBEDO*=1.+.16*lip*(field(q*vec2(997.,96.))-.5)*layer;
		ROUGHNESS=.582+.16*pores-.129*film-.165*lip;
		SPECULAR=.137;
		SSS_STRENGTH=.077;
		NORMAL=normalize(n+vec3(pores-.5,field(q*1152.)-.5,0.)*.045*detail);
		BACKLIGHT=ALBEDO*vec3(.23,.076,.041);
		if(mode==3){
			vec3 forward=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(0.,0.,-1.));
			NORMAL=normalize(mix(n,forward,.65));
			SPECULAR=.06;
			ROUGHNESS=.76;
		}
	}else if(mode==1){
		float r=length(UV);
		float a=atan(UV.y,UV.x+.00001);
		float fibre=field(vec2(a*26.,r*4.));
		vec3 iris=mix(vec3(.059,.026,.013),vec3(.34,.155,.061),fibre)*(.68-.52*UV.y);
		iris*=1.-.79*smoothstep(.7,.97,r);
		iris=mix(vec3(.004,.003,.003),iris,smoothstep(.51,.58,r));
		ALBEDO=mix(iris,vec3(.64,.59,.53),smoothstep(.89,1.,r))*(.81-.36*UV.y);
		ROUGHNESS=.46;
		SPECULAR=.021;
		ALBEDO*=.98-.37*smoothstep(1.12,2.38,abs(UV.x));
		ALBEDO+=vec3(.072,.017,.01)*smoothstep(1.84,2.28,abs(UV.x));
		ALBEDO*=1.-.32*smoothstep(.06,.91,UV.y);
		vec2 spot=UV-vec2(-.28,.3)-.17*reflect(-VIEW,n).xy;
		EMISSION=vec3(.82,.91,1.)*(.95-.95*smoothstep(.061,.205,length(spot)))+vec3(.37,.264,.147)*(1.-smoothstep(.016,.105,length(UV-vec2(.32,-.42))));
	}else{
		float fibres=field(vec2(UV.x*24.+.19*sin(UV.y*7.+UV.x*9.),UV.y*2.8));
		float aa=1.-smoothstep(.02,.13,fwidth(UV.x));
		ALBEDO*=.86+.27*fibres+aa*(fibres-.5)*.92;
		ROUGHNESS=.43+.24*fibres;
		SPECULAR=.14;
		if(mode==2){
			float facing=max(0.,dot(n,VIEW));
			vec3 world_n=mat3(INV_VIEW_MATRIX)*n;
			float lobe=exp(-8.*abs(world_n.y-.56+.12*sin(local_pos.x*55.)));
			ALBEDO*=.73+.44*smoothstep(1.47,1.7,local_pos.y);
			EMISSION=ALBEDO*lobe*(.12+.48*fibres)*facing;
			ALBEDO*=.88+.33*field(vec2(UV.x*10.,UV.y*.82));
			BACKLIGHT=.26*ALBEDO;
			RIM=.08;
			RIM_TINT=.79;
		}
	}
}
