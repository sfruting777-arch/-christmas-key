shader_type spatial;
varying vec3 location;
void vertex(){location=MODEL_MATRIX[3].xyz;}
void fragment(){
	float hue=fract(sin(dot(floor(location*19.0),vec3(12.989,4.141,78.233)))*43758.545);
	ALBEDO=mix(vec3(0.30,0.014,0.025),vec3(0.57,0.042,0.018),hue*0.6);
	float wax=pow(max(0.0,NORMAL.y),3.0);
	ALBEDO=mix(ALBEDO,vec3(0.67,0.61,0.64),wax*0.13);
	ROUGHNESS=0.38;
	SPECULAR=0.38;
}
