shader_type spatial;
render_mode cull_disabled;
uniform sampler2D needles_map : source_color, filter_linear_mipmap, repeat_disable;
void vertex(){
 vec3 origin = MODEL_MATRIX[3].xyz;
 vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 float wave = dot(p.xz,vec2(0.34,0.17));
 float gust = 0.52+0.38*sin(TIME*0.73-wave);
 float bend = UV.y*UV.y*gust*(1.0-smoothstep(14.0,32.0,distance(origin,CAMERA_POSITION_WORLD)));
 float flutter = sin(TIME*2.1-wave+p.y*0.81);
 VERTEX += vec3(0.067*flutter,0.048*sin(TIME*2.6+wave+p.y),0.026*flutter)*bend;
}
void fragment(){
 vec4 spruce = texture(needles_map,UV);
 ALBEDO = spruce.rgb*COLOR.rgb;
 ALPHA = spruce.a;
 ALPHA_SCISSOR_THRESHOLD = 0.38;
 ROUGHNESS = 0.94;
}
