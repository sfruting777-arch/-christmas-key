shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){pos = VERTEX;}
void fragment(){
 float dist = abs(pos.x-4.0*sin(pos.z*.14));
 float grain = fract(52.982*fract(dot(floor(pos.xz*85.0),vec2(.06711,.00583))));
 float closeup = 1.0-smoothstep(1.5,9.0,length(VERTEX));
 float bank = smoothstep(1.05,2.0,dist+.12*sin(pos.z*3.));
 ALBEDO=mix(vec3(.54,.62,.75),vec3(.82,.86,.94),bank)+.065*(grain-.5)*closeup;
 ROUGHNESS=.83;
 EMISSION = vec3(.32,.36,.4)*step(.995,grain)*closeup;
}
