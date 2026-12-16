shader_type spatial;
render_mode cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){ pos = VERTEX; }

float crystal(vec2 cell){
 vec3 p = fract(cell.xyx*vec3(0.1031,0.1030,0.0973));
 p += dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}

void fragment(){
 vec2 p = pos.xz;
 float z = p.y;
 float range_m = length(VERTEX);
 float near_mask = 1.0-smoothstep(3.0,14.0,range_m);
 float lane = p.x-4.0*sin(z*0.14);
 float d = abs(lane)*inversesqrt(1.0+pow(abs(0.56*cos(z*0.14)),2.0));
 float width_m = 1.72+0.13*sin(z*0.57)+0.08*sin(z*1.13);
 float clearing = smoothstep(4.8,10.0,length(p-vec2(2.58,5.0)));
 float drift = texture(powder,p*vec2(0.032,0.055)).r-0.5;
 float crust = texture(powder,p*vec2(0.24,0.36)).r-0.5;
 float dust = texture(powder,p*1.21).r-0.5;
 float edge = d-width_m+0.09*sin(1.6*p.x+z)+0.42*drift+0.14*crust;
 float path = (1.0-smoothstep(-0.45,0.36,edge))*clearing;
 float ridge = (1.0-smoothstep(0.0,0.45,abs(edge-0.36)))*clearing;
 // Paired hind feet and smaller forefeet leading into the clearing.
 float stripe = lane-0.49*sin(0.75*z)-0.2*sin(1.64*z);
 float stride = fract(z/0.42+0.12*sin(3.0*z))-0.5;
 vec2 track = vec2(abs(stripe),stride*0.42);
 float back = length((track-vec2(0.054,-0.045))/vec2(0.031,0.058));
 float front = length((track-vec2(0.025,0.068))/vec2(0.021,0.03));
 float print_d = min(back,front);
 float mark = (1.0-smoothstep(0.52,1.12,print_d))*near_mask*smoothstep(7.5,9.0,z)*(1.0-smoothstep(32.0,34.0,z));
 vec3 snow = mix(vec3(0.81,0.86,0.94),vec3(0.55,0.63,0.76),path);
 snow += 0.17*drift+0.15*crust+0.14*dust+0.054*ridge;
 ALBEDO = snow*(1.0-0.39*mark);
 vec2 slope = vec2(crust,dust)*0.24+vec2(drift,-drift)*0.12;
 NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.0,slope.y,0.0)).xyz*near_mask);
 ROUGHNESS = 0.92-0.18*path;
 float seed = crystal(floor(p*124.0));
 vec3 eye = normalize(CAMERA_POSITION_WORLD-pos);
 float glint = pow(max(0.0,cos(seed*635.0+dot(eye,vec3(31.0,15.0,23.0)))),12.0);
 EMISSION = vec3(0.57,0.69,0.86)*glint*smoothstep(0.978,1.0,seed)*near_mask;
}
