shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;
varying float mark_opacity;
void vertex() { mark_opacity = INSTANCE_CUSTOM.r; }
void fragment() {
 vec2 p = UV - vec2(0.5);
 // Two pointed impressions of a cloven hoof.
 p.x=abs(p.x);
 float tip = 0.095 * smoothstep(-0.28,0.42,p.y);
 float r = length((p-vec2(.155-tip,.015))/vec2(.12,.38));
 float mask = 1.0-smoothstep(.77,1.10,r);
 if (mask < .005 || mark_opacity < .002) discard;
 ALBEDO = mix(vec3(.25,.36,.48),vec3(.57,.68,.79),smoothstep(.62,1.08,r));
 ALPHA = .54*mask*mark_opacity;
}
