shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){pos = VERTEX;}
void fragment(){
 float dist = abs(pos.x-4.0*sin(pos.z*.14));
 vec3 h = fract(floor(pos.xzx*95.0)*vec3(.1031,.1030,.0973));
 h += dot(h,h.yzx+33.33);
 float grain = fract((h.x+h.y)*h.z);
 float closeup = 1.0-smoothstep(1.5,9.0,length(VERTEX));
 float bank = smoothstep(1.05,2.0,dist+.12*sin(pos.z*3.));
 ALBEDO=mix(vec3(.54,.62,.75),vec3(.82,.86,.94),bank)+.065*(grain-.5)*closeup;
 ROUGHNESS=.83;
 EMISSION = vec3(.14,.16,.19)*smoothstep(.998,1.0,grain)*closeup;
}
