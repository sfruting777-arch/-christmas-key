shader_type sky;
void sky(){
 vec3 d = normalize(vec3(0.34,0.21,-1.0));
 float r = length(EYEDIR-d);
 float h = max(EYEDIR.y,0.0);
 vec3 col = mix(vec3(.57,.32,.25),vec3(.026,.085,.19),1.0-exp(-4.5*h));
 col += vec3(.46,.19,.045)*exp(-5.0*r);
 col += vec3(1.2,.79,.35)*(1.0-smoothstep(.013,.016,r));
 COLOR = col;
}
