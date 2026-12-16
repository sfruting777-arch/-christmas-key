shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
	VERTEX.z += .029*sin(21.*UV.x+3.*TIME+VERTEX.y)*UV.y;
}
void fragment() {
	// The curved stream mesh is parameterised in time of flight. Flow
	// naturally gathers speed on the way down, while the ice stays fixed.
	vec2 q = vec2(p.x + .045*sin(UV.y*5.+1.9*TIME),UV.y);
	float band = texture(powder,vec2(q.x*.46,q.y*.34-TIME*.23)).r;
	float fine = texture(powder,vec2(q.x*1.18,q.y*.9-TIME*.57)).r;
	float spray = texture(powder,vec2(q.x*.37,p.y*.32+TIME*.91)).r;
	float froth = smoothstep(.78,.995,UV.y+.10*(spray-.5));
	float edge = smoothstep(.53,1.,abs(UV.x)+.18*(band-.5));
	float centre = (1.-smoothstep(0.,1.,abs(UV.x)))*sin(UV.y*3.14159);
	float frozen = smoothstep(.68,1.,abs(UV.x)+.29*(texture(powder,p.xy*vec2(.6,.04)).r-.5));
	float silk = clamp(.41+(band-.5)*1.7+(fine-.5)*.86,0.,1.);
	vec3 water = mix(vec3(.011,.162,.32),vec3(.38,.95,1.16),silk);
	water += vec3(.04,.44,.47)*centre*(.63+fine);
	water = mix(water,vec3(.19,.56,.85),edge*.59);
	water += vec3(.38,.48,.61)*smoothstep(.62,.88,fine);
	water += vec3(.39,.72,.87)*froth*(.48+.95*spray);
	water *= .73+.33*smoothstep(.49,.91,spray);
	ALBEDO = mix(water,vec3(.15,.39,.63)*(.60+band),frozen);
}
