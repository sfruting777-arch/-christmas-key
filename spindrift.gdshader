shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying float seed;
varying float kind;
void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	seed = pos.x*2.71+pos.z*1.59;
	kind = length(MODEL_MATRIX[2].xyz);
	vec2 scale_xy = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	float motion = TIME*.67+seed;
	pos.x += .23*sin(motion);
	pos.y += .14*cos(motion*.89);
	VERTEX = (VIEW_MATRIX*vec4(pos,1.)).xyz + vec3(VERTEX.xy*scale_xy,0.);
	MODELVIEW_MATRIX = mat4(1.);
}
void fragment() {
	vec2 uv = UV-.5;
	float falloff = max(0.,1.-4.*dot(uv,uv));
	float billow = texture(powder,uv*vec2(.55,.35)+vec2(seed-.072*TIME,.067*TIME)).r;
	float haze = smoothstep(.17,.87,billow);
	float glow = step(1.5,kind);
	ALBEDO = mix(vec3(.4,.74,.9),vec3(.04,.63,.81),glow);
	ALPHA = falloff*falloff*mix(.19*haze,.22,glow);
}
