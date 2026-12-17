shader_type spatial;
render_mode cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
uniform bool glade_trail = false;
varying vec3 pos;
void vertex(){ pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }

float crystal(vec2 cell){
 vec3 p = fract(cell.xyx*vec3(0.1031,0.1030,0.0973));
 p += dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}

void fragment(){
 vec2 p = pos.xz;
 float z = p.y;
 float range_m = length(VERTEX);
 float near_mask = 1.0-smoothstep(4.0,15.0,range_m);
 float lane = p.x-4.0*sin(z*0.14);
 float d = abs(lane)*inversesqrt(1.0+pow(abs(0.56*cos(z*0.14)),2.0));
 float width_m = 1.72+0.13*sin(z*0.57)+0.08*sin(z*1.13);
 float clearing = smoothstep(4.8,10.0,length(p-vec2(2.58,5.0)));
 float drift = texture(powder,p*vec2(0.032,0.055)).r-0.5;
 float crust = texture(powder,p*vec2(0.24,0.36)).r-0.5;
 float dust = texture(powder,p*1.21).r-0.5;
 float edge = d-width_m+0.09*sin(1.6*p.x+z)+0.42*drift+0.14*crust;
 float path = (1.0-smoothstep(-0.55,0.50,edge))*clearing;
 float ridge = (1.0-smoothstep(0.0,0.57,abs(edge-0.36)))*clearing;
 // Only the waterfall mesh carries the new packed lane in its UVs.
 if (glade_trail && p.x < -4.7) {
  float bank = UV.x+0.32*drift+0.12*crust;
  path = (1.0-smoothstep(-0.47,0.32,bank))*UV.y;
  ridge = (1.0-smoothstep(0.0,0.55,abs(bank-0.16)))*UV.y;
 }
 vec3 snow = mix(vec3(0.86,0.90,0.96),vec3(0.73,0.79,0.87),path);
 snow += 0.10*drift+0.085*crust+0.022*dust+0.034*ridge;
 ALBEDO = clamp(snow,vec3(0.0),vec3(1.0));
 // Gentle microrelief on fresh snow, subdued on the compacted path.
 vec2 uv=p*0.72;
 float dx=texture(powder,uv+vec2(0.008,0.0)).r-texture(powder,uv-vec2(0.008,0.0)).r;
 float dz=texture(powder,uv+vec2(0.0,0.008)).r-texture(powder,uv-vec2(0.0,0.008)).r;
 vec2 slope=vec2(dx,dz)*(1.0-0.62*path)*0.18;
 NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.0,slope.y,0.0)).xyz*near_mask);
 ROUGHNESS = 0.91-0.13*path;
 SPECULAR=0.20;
 // Small view-dependent crystals, faded before they can alias in the distance.
 vec2 grid=p*110.0;
 vec2 cell=floor(grid);
 float seed=crystal(cell);
 vec2 center=vec2(crystal(cell+19.1),crystal(cell+73.7))*0.60+0.20;
 float footprint=max(length(dFdx(grid)),length(dFdy(grid)));
 float grain=1.0-smoothstep(0.09,0.19+min(footprint,0.35),length(fract(grid)-center));
 vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
 float glint=pow(max(0.0,cos(seed*635.0+dot(eye,vec3(31.0,15.0,23.0)))),16.0);
 float resolved=1.0-smoothstep(0.35,1.10,footprint);
 EMISSION=vec3(0.45,0.58,0.75)*glint*grain*smoothstep(0.965,0.995,seed)*near_mask*resolved*0.65;
}
