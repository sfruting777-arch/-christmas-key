shader_type sky;

float star_hash(vec2 cell){
 vec3 p=fract(vec3(cell.x,cell.y,cell.x)*vec3(0.1031,0.1030,0.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}

void sky(){
 vec3 d=normalize(vec3(0.34,0.21,-1.0));
 float r=length(EYEDIR-d);
 float h=max(EYEDIR.y,0.0);
 // Original clear-sky palette and brightness.
 vec3 col=mix(vec3(.57,.32,.25),vec3(.026,.085,.19),1.0-exp(-4.5*h));
 col+=vec3(.46,.19,.045)*exp(-5.0*r);
 col+=vec3(1.2,.79,.35)*(1.0-smoothstep(.013,.016,r));
 // A sparse stationary star field. Stars only add light to the existing sky.
 vec2 grid=SKY_COORDS*vec2(256.0,128.0);
 vec2 cell=floor(grid);
 float seed=star_hash(cell);
 vec2 center=vec2(star_hash(cell+19.1),star_hash(cell+73.7))*0.5+0.25;
 vec2 delta=fract(grid)-center;
 delta.x*=max(0.20,sqrt(max(0.0,1.0-h*h)));
 float distance_to_center=length(delta);
 float radius=mix(0.045,0.10,star_hash(cell+31.7));
 float aa=max(fwidth(distance_to_center),0.012);
 float point=1.0-smoothstep(max(0.0,radius-aa),radius+aa,distance_to_center);
 float visible=step(0.992,seed)*smoothstep(0.08,0.28,h)*(1.0-smoothstep(0.94,0.99,h));
 float strength=mix(0.28,0.72,star_hash(cell+9.3));
 col+=vec3(0.82,0.89,1.0)*point*visible*strength;
 COLOR=col;
}
