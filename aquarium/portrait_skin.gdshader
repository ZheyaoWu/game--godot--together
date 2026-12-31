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
}
void fragment(){
	vec3 n=normalize(NORMAL);
	ALBEDO=COLOR.rgb;
	vec2 q=local_pos.xy+local_pos.z*vec2(.53,.21);
	if(mode==0 || mode==3){
		float detail=1.-smoothstep(.00038,.0013,length(fwidth(q)));
		float pores=field(q*1480.);
		float flush=field(q*69.)+.32*field(q*224.)-.66;
		float cheek=exp(-pow(abs(abs(local_pos.x)-.053)*27.,2.));
		float speckle=smoothstep(.83,.98,field((local_pos.xy+local_pos.z*vec2(.23,.09))*461.))*smoothstep(.3,.75,field(q*81.))*cheek;
		ALBEDO*=vec3(.94,.91,.9)+vec3(.066,.13,.12)*flush+(.105*(pores-.5)-.31*speckle)*detail;
		float film=exp(-55.*abs(local_pos.x))*smoothstep(1.47,1.53,local_pos.y);
		ROUGHNESS=.57+.11*pores-.103*film;
		SPECULAR=.26;
		NORMAL=normalize(n+vec3(pores-.5,field(q*1152.)-.5,0.)*.078*detail);
		BACKLIGHT=ALBEDO*vec3(.16,.052,.028);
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
		vec3 iris=mix(vec3(.043,.017,.009),vec3(.274,.127,.041),fibre)*(.68-.52*UV.y);
		iris*=1.-.79*smoothstep(.7,.97,r);
		iris=mix(vec3(.004,.003,.003),iris,smoothstep(.41,.48,r));
		ALBEDO=mix(iris,vec3(.46,.397,.34),smoothstep(.89,1.,r))*(.89-.33*UV.y);
		ROUGHNESS=.54;
		SPECULAR=0.;
		ALBEDO*=.95;
		ALBEDO*=1.-.32*smoothstep(.06,.91,UV.y);
		vec2 spot=UV-vec2(-.28,.3);
		EMISSION=vec3(.82,.91,1.)*(.95-.95*smoothstep(.042,.189,length(spot)));
	}else{
		float fibres=field(vec2(UV.x*42.+.42*sin(UV.y*7.+UV.x*9.),UV.y*1.8));
		float aa=1.-smoothstep(.02,.13,fwidth(UV.x));
		ALBEDO*=.86+.27*fibres+aa*(fibres-.5)*.92;
		ROUGHNESS=.48+.16*fibres;
		SPECULAR=.14;
		if(mode==2){
			float facing=max(0.,dot(n,VIEW));
			vec3 world_n=mat3(INV_VIEW_MATRIX)*n;
			float lobe=exp(-8.*abs(world_n.y-.56+.12*sin(local_pos.x*55.)));
			ALBEDO*=.73+.44*smoothstep(1.47,1.7,local_pos.y);
			EMISSION=ALBEDO*lobe*(.31+.76*fibres)*facing;
			RIM=.13;
			RIM_TINT=.79;
		}
	}
}
