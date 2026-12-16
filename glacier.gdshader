shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	// Bubbles and milky, lengthwise seams trapped in the ice.
	vec2 q = vec2(p.x-.41*p.z,p.y);
	float cloud = texture(powder,q*.123).r;
	q.x += .042*cloud;
	float ribs = texture(powder,q*vec2(.45,.022)).r;
	float vein = texture(powder,q*vec2(1.37,.074)).r;
	float dust = texture(powder,q*1.5).r;
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0-clamp(abs(dot(n,VIEW)),0.,1.),3.);
	float scatter = clamp(UV.y*.76+1.43*(ribs-.46)+.52*(vein-.5)+.38*(cloud-.5),0.,1.);
	float frost = smoothstep(.2,1.,UV.x+.35*(dust-.5));
	float line = smoothstep(.69,.85,vein)*(.34+cloud);
	float backlight = 1.-smoothstep(.0,5.4,length((p-vec3(1.35,3.,-4.8))*vec3(1.,.48,1.)));
	vec3 deep = vec3(.017,.083,.201);
	vec3 blue = mix(deep,vec3(.22,.54,.81),scatter);
	blue += vec3(.042,.34,.41)*backlight*(.42+scatter);
	blue += vec3(.25,.42,.48)*line;
	blue = mix(blue,vec3(.72,.91,1.19)*(.72+.49*cloud),frost);
	float flicker = max(0.,cos(3.5*TIME+19.*p.y+5.*p.x));
	float spark = smoothstep(.73,.88,dust)*pow(flicker,12.);
	float sheen = pow(max(0.,dot(reflect(-VIEW,n),normalize(mat3(VIEW_MATRIX)*vec3(-.63,.68,.38)))),24.);
	float facet = clamp(dot(n,normalize(mat3(VIEW_MATRIX)*vec3(-.68,.47,.57))),0.,1.);
	blue *= .61+.52*facet;
	blue += vec3(.21,.13,.063)*frost*facet;
	ALBEDO = blue + vec3(.87,1.,1.25)*spark+vec3(.49,.79,.94)*(rim*(.4+.6*vein)+sheen*.68);
}
