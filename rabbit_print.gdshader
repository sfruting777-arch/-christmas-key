shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float revealed_hop = 0.0;
varying float hop_id;
void vertex(){
 hop_id=UV.x;
}
void fragment(){
 if(hop_id>revealed_hop+0.1){
  discard;
 }
 ALBEDO=COLOR.rgb;
 ALPHA=COLOR.a;
}
