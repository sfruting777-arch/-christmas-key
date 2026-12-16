shader_type spatial;
uniform sampler2D feathers : source_color, filter_linear_mipmap;
uniform float turn;
uniform float nod;
uniform float blink;

mat2 rotation2(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	// Eye centres measured in the original Sentinel mesh.
	vec3 eye = VERTEX.z > 0.095 ? vec3(0.267,0.376,0.132) : vec3(0.371,0.381,0.048);
	float lid = 1.0-smoothstep(0.028,0.054,distance(VERTEX,eye));
	VERTEX.y = mix(VERTEX.y,eye.y,blink*lid*0.94);
	float neck = smoothstep(0.133,0.277,VERTEX.y);
	vec3 center = vec3(0.246,0.32,0.013);
	vec3 p = VERTEX-center;
	mat2 pitch = rotation2(-nod*neck);
	mat2 yaw = rotation2(-turn*neck);
	p.xy = pitch*p.xy;
	p.xz = yaw*p.xz;
	NORMAL.xy = pitch*NORMAL.xy;
	NORMAL.xz = yaw*NORMAL.xz;
	VERTEX = p+center;
}

void fragment(){
	ALBEDO = texture(feathers,UV).rgb;
	ROUGHNESS = 0.86;
	SPECULAR = 0.2;
	RIM = 0.18;
	RIM_TINT = 0.85;
}
