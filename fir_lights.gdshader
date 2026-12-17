shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform float brightness = 0.0;
varying float intensity;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float seed = dot(center, vec3(8.19, 12.13, 3.78));
	float twinkle = 0.5 + 0.5*sin(TIME*(1.65+0.58*cos(seed))+seed);
	intensity = brightness * (0.67+0.48*twinkle*twinkle);
	// A single small billboard contains the lamp core and the soft halo.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(center,1.0));
	VERTEX *= size;
}

void fragment() {
	float r = length(UV-vec2(0.5))*2.0;
	float core = 1.0-smoothstep(0.044,0.115,r);
	float glow = max(0.0,1.0-r);
	ALBEDO = vec3(3.15,2.12,1.04)*core + vec3(0.91,0.45,0.118)*glow*glow*glow;
	ALPHA = intensity*glow*smoothstep(0.75,1.6,-VERTEX.z);
}
