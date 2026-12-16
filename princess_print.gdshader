shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;

instance uniform float opacity = 1.0;
instance uniform vec2 terrain_origin;
instance uniform vec3 heights0;
instance uniform vec3 heights1;
instance uniform vec3 heights2;

void vertex() {
	// The ground is a 0.5 m grid, divided along the same diagonal as Winter's mesh.
	vec2 cell = clamp((VERTEX.xz - terrain_origin) * 2.0, vec2(0.0), vec2(1.9999));
	ivec2 i = ivec2(floor(cell));
	vec2 f = fract(cell);
	vec3 near_row = i.y == 0 ? heights0 : heights1;
	vec3 far_row = i.y == 0 ? heights1 : heights2;
	float a = near_row[i.x];
	float b = near_row[i.x + 1];
	float c = far_row[i.x];
	float d = far_row[i.x + 1];
	VERTEX.y = (f.x + f.y <= 1.0)
		? a + (b - a) * f.x + (c - a) * f.y
		: d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
	VERTEX.y += 0.006;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(0.12, 0.24);
	// A pump leaves a wide forefoot and a separate small heel indentation.
	float fore = length((p - vec2(0.0, 0.040)) / vec2(0.035, 0.055));
	float heel = length((p - vec2(0.0, -0.064)) / vec2(0.014, 0.020));
	float r = min(fore, heel);
	float mask = 1.0 - smoothstep(0.74, 1.13, r);
	if (mask < 0.003 || opacity <= 0.0) {
		discard;
	}
	ALBEDO = mix(vec3(0.24, 0.34, 0.48), vec3(0.55, 0.65, 0.78), smoothstep(0.64, 1.12, r));
	ALPHA = 0.54 * mask * opacity;
}
