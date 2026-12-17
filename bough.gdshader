shader_type spatial;
render_mode cull_disabled;
uniform sampler2D needles_map : source_color, filter_linear_mipmap, repeat_disable;
// Only the glade material enables this. Leave the orbit clear when a
// branch passes between the camera and the princess in the narrow lane.
uniform float clear_depth = 0.0;
varying float tree_tone;
void vertex(){
 vec3 origin = MODEL_MATRIX[3].xyz;
 tree_tone=fract(sin(dot(origin.xz,vec2(12.9898,78.233)))*43758.5453);
 vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 float wave = dot(p.xz,vec2(0.34,0.17));
 float gust = 0.52+0.38*sin(TIME*0.73-wave);
 float bend = UV.y*UV.y*gust*(1.0-smoothstep(14.0,32.0,distance(origin,CAMERA_POSITION_WORLD)));
 float flutter = sin(TIME*2.1-wave+p.y*0.81);
 VERTEX += vec3(0.067*flutter,0.048*sin(TIME*2.6+wave+p.y),0.026*flutter)*bend;
}
void fragment(){
 vec4 spruce = texture(needles_map,UV);
 float snow_mask=smoothstep(0.42,0.76,dot(spruce.rgb,vec3(0.2126,0.7152,0.0722)));
 vec3 tint=mix(vec3(0.90,0.97,0.95),vec3(1.03,1.01,0.94),tree_tone);
 ALBEDO = spruce.rgb*COLOR.rgb*mix(tint,vec3(1.0),snow_mask);
 ALPHA = spruce.a * smoothstep(clear_depth - 0.32, clear_depth, -VERTEX.z);
 ALPHA_SCISSOR_THRESHOLD = 0.38;
 ROUGHNESS = 0.94;
}
