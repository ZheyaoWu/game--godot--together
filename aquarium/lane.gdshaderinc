uniform float lift;
float deck(float z){return lift*(1.-smoothstep(23.,51.,abs(z+106.)));}
void on_road(inout vec3 p,inout vec3 n,vec4 data,float ground,float clock){
 float s=sign(data.y);
 if(data.z< -600.){
  // Pause with the nose clear of the stop bar, then ease into the next block.
  float cycle=(clock+7.)/14.;
  float t=smoothstep(0.,5.35,fract(cycle)*14.);
  float x=mod(18.*(data.x+s*(floor(cycle)+t))-s*4.39+99.,216.)-90.;
  p.xz*=s;
  n.xz*=s;
  p+=vec3(x,-42.79,data.z+600.+data.w);
 }else if(data.z>0.){
  float z=mod(data.x+clock*data.y,344.)-330.;
  float grade=(deck(z+.6)-deck(z-.6))/1.2;
  vec3 forward=normalize(vec3(0.,grade,1.))*s;
  mat3 frame=mat3(forward,vec3(0.,1.,-grade)*abs(forward.z),vec3(-s,0.,0.));
  p=frame*p+vec3(data.z-500.+data.w,-41.46+deck(z),z);
  if(ground>0.) p.y=-41.452+deck(p.z);
  n=frame*n;
 }else{
  float x=mod(data.x+clock*data.y,980.)-490.;
  p.xz*=s;
  n.xz*=s;
  p+=vec3(x,-42.76,data.z+data.w);
 }
}
