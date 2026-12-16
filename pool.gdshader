shader_type spatial;
render_mode unshaded;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
uniform sampler2D fissures : repeat_enable, filter_linear_mipmap;
uniform vec2 center;
uniform vec2 radii;
uniform float freeze = 0.0;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q = p.xz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
	float dist = length(q-vec2(1.35,-3.9));
	float radius = length((q-center)/radii);
	vec2 rotated = mat2(vec2(.80,-.60),vec2(.60,.80))*q;
	float frost = texture(powder,rotated*.086).r;
	float dust = texture(powder,(q+.48*frost)*.36).r;
	float distance_to_ice = radius+.41*(frost-.5)+.19*(dust-.5)+.23*freeze;
	float crust = smoothstep(.846,1.023,distance_to_ice);
	float seam = texture(fissures,(q+vec2(frost,dust)*vec2(.34,.077))*.053+.5).r;
	float crack = 1.-smoothstep(.008,.035+fwidth(seam),seam);
	float wave = texture(powder,q*vec2(.12,.42)+vec2(.04,.18)*TIME).r;
	float chop = texture(powder,q*vec2(.23,1.14)-vec2(.037,.35)*TIME).r;
	float ripple = sin(9.*dist-4.*TIME+5.*wave+5.*frost)/(1.+dist*1.3);
	float drift = (wave+.49*chop-.745+.26*ripple)*(1.-crust);
	// Intersect the reflected view ray with the far bank. This keeps the
	// glacier's reflection aligned while orbiting without a second camera.
	vec3 ray = reflect(-eye,vec3(0.,1.,0.));
	float span = max(0.,q.y+5.5)/max(.12,-ray.z);
	vec2 mirror = vec2(q.x-1.35,0.) + ray.xy*span;
	mirror += vec2(drift*1.74,drift*.96);
	float stripes = texture(powder,mirror*vec2(.22,.033)).r;
	float wall = 1.-smoothstep(2.2,5.7,abs(mirror.x)+.26*mirror.y+1.47*(stripes-.5));
	float falls = (1.-smoothstep(.2,1.78,abs(mirror.x)))*smoothstep(.03,.5,-ray.z);
	vec3 reflection = mix(vec3(.056,.122,.233),vec3(.25,.68,1.1),wall)*(.27+stripes);
	reflection += vec3(.08,.69,.68)*falls*stripes;
	float fresnel = pow(1.-clamp(eye.y,0.,1.),3.);
	float light = 1.-smoothstep(.31,7.35,dist+.7*(frost-.5));
	vec3 lake = mix(vec3(.016,.096,.189),vec3(.018,.47,.59),light);
	lake = mix(lake,reflection,.23+.61*fresnel);
	lake += vec3(.25,.47,.6)*max(0.,drift+.14)*(.27+fresnel);
	lake += vec3(.17,.73,.75)*(1.-smoothstep(.5,2.5,dist+wave*.7));
	float advancing = (1.-smoothstep(.0,.041,abs(distance_to_ice-.935)))*4.*freeze*(1.-freeze);
	lake += vec3(.13,.45,.63)*advancing;
	vec3 pack = vec3(.15,.31,.48)*(.59+frost+.28*dust)+.27*reflection;
	pack += vec3(.53,.67,.74)*crack*(.54+.66*dust);
	pack += vec3(.34,.44,.47)*smoothstep(.89,1.04,radius+.17*(dust-.5));
	ALBEDO = mix(lake,pack,crust);
}
