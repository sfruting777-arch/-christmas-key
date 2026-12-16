shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;

varying float mark_opacity;

// Footprint transforms are fitted to the terrain once at placement.
// The entire trail is one MultiMesh, with only opacity changing over time.
void vertex() {
	mark_opacity = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec2 p = UV-vec2(0.5);
	float pad = length((p-vec2(0.0,-0.07))/vec2(0.24,0.32));
	float t1 = length((p-vec2(-0.24,0.24))/vec2(0.105,0.15));
	float t2 = length((p-vec2(0.0,0.34))/vec2(0.11,0.15));
	float t3 = length((p-vec2(0.24,0.24))/vec2(0.105,0.15));
	float r = min(pad,min(t1,min(t2,t3)));
	float mask = 1.0-smoothstep(.72,1.08,r);
	if (mask<.005 || mark_opacity<.002) discard;
	ALBEDO = mix(vec3(.24,.34,.48),vec3(.58,.70,.83),smoothstep(.63,1.09,r));
	ALPHA = .65*mask*mark_opacity;
}
