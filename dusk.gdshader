shader_type sky;
uniform sampler2D cirrus : repeat_enable, filter_linear_mipmap;

void sky(){
 vec3 d=normalize(vec3(0.34,0.21,-1.0));
 float r=length(EYEDIR-d);
 float h=max(EYEDIR.y,0.0);
 // Retain the existing winter sunset, adding a gentle violet middle band.
 vec3 col=mix(vec3(.57,.32,.25),vec3(.026,.085,.19),1.0-exp(-4.5*h));
 float lavender=exp(-pow((h-0.18)/0.17,2.0));
 col+=vec3(0.034,0.018,0.050)*lavender;
 col+=vec3(.46,.19,.045)*exp(-5.0*r);
 // A cached seamless noise map provides wispy layers without a ray-marched volume.
 vec2 uv=SKY_COORDS;
 float broad=texture(cirrus,vec2(uv.x*3.0,uv.y*7.0)).r;
 float fine=texture(cirrus,vec2(uv.x*6.0+0.21,uv.y*19.0)).r;
 float sheets=smoothstep(0.44,0.70,broad);
 float strands=smoothstep(0.35,0.74,fine);
 float opacity=sheets*(0.12+0.34*strands);
 opacity*=smoothstep(0.015,0.09,h)*(1.0-smoothstep(0.65,0.91,h));
 vec3 cloud=mix(vec3(0.67,0.44,0.40),vec3(0.36,0.44,0.58),smoothstep(0.02,0.48,h));
 cloud+=vec3(0.12,0.055,0.018)*exp(-3.8*r);
 col=mix(col,cloud,opacity);
 col+=vec3(1.2,.79,.35)*(1.0-smoothstep(.013,.016,r));
 COLOR=col;
}
