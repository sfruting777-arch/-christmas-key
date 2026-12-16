shader_type spatial;
render_mode cull_disabled;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() {
	p = VERTEX;
}
void fragment() {
	// Oblique seams wrap around the faces of the rock.
	vec2 plane = vec2(p.x - .53*p.z, p.y + .21*p.x + .26*p.z);
	float swirl = texture(powder,plane*.081).r;
	plane += vec2(swirl*.49,swirl*.73);
	float strata = texture(powder, plane*vec2(.117,.193)).r;
	float grit = texture(powder, plane*.65).r;
	float seam = abs(strata - .47 + .094*(grit-.5));
	float frost = smoothstep(.08,.77,UV.x+.44*(grit-.5)+.2*(strata-.5));
	vec3 stone = mix(vec3(.024,.028,.045),vec3(.32,.262,.24),strata);
	stone *= (.58 + .51*grit + .32*smoothstep(.002,.024,seam))*(.46+.54*UV.y);
	vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	float sun = smoothstep(-.25,1.,dot(n,vec3(-.73,.63,.29)));
	float cover = smoothstep(.14,1.,UV.y);
	vec3 cap = vec3(.7,.79,.96)*(.89+.16*grit);
	stone *= .47+.83*sun+.45*strata;
	ALBEDO = mix(stone,cap,frost);
	ROUGHNESS = .85;
	float bounce = 1.0 - smoothstep(3.,10.,distance(p,vec3(1.,2.,-5.)));
	EMISSION = vec3(.021,.023,.03)*UV.y + vec3(.32,.198,.145)*sun*cover*(.22+.78*frost)
		+ vec3(.06,.093,.14)*cover*frost + vec3(.011,.13,.19)*bounce*(.28+.72*frost);
}
