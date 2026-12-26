shader_type sky;
// Half past nine in the summer: the last of the light along the bottom, stars coming out at the top, and then somebody lights a match.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec3 fire_dir = vec3(0.08, 0.0, -1.0);
uniform float fire = 0.0;                       // how bright it is down there
uniform vec3 west = vec3(0.62, 0.0, -0.78);     // where the sun went
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR; float h = max(d.y, 0.0); vec2 f2 = normalize(d.xz + 1e-5); float w = dot(f2, normalize(west.xz)) * 0.5 + 0.5; w = w * w;
	vec3 zen = vec3(0.0085, 0.0135, 0.040), mid = vec3(0.030, 0.046, 0.105), low = mix(vec3(0.075, 0.082, 0.150), vec3(0.42, 0.205, 0.130), w), rim = mix(vec3(0.090, 0.090, 0.140), vec3(0.78, 0.36, 0.13), w);
	vec3 col = mix(mid, zen, smoothstep(0.18, 0.85, h)); col = mix(low, col, smoothstep(0.02, 0.32, h)); col = mix(rim, col, smoothstep(0.0, 0.11, h));
	// a few long thin clouds, lit from underneath by whatever there is
	float a = atan(d.x, -d.z); float n = texture(macro, vec2(a / 6.2831853 * 2.0 + TIME * 0.0004, h * 4.6 + 0.31)).r * 0.66 + texture(macro, vec2(a / 6.2831853 * 6.0 + 0.17, h * 11.0 + 0.17)).g * 0.34;
	float band = smoothstep(0.03, 0.12, h) * smoothstep(0.52, 0.20, h), cl = smoothstep(0.50, 0.80, n) * band;
	vec3 under = mix(vec3(0.050, 0.055, 0.095), vec3(0.62, 0.27, 0.17), w * smoothstep(0.42, 0.05, h));
	vec3 fd = normalize(fire_dir); float c = max(dot(d, fd), 0.0);
	under += vec3(1.0, 0.52, 0.22) * fire * (pow(c, 5.0) * 0.55 + 0.03);
	col = mix(col, under, cl * 0.62);
	col += vec3(1.0, 0.50, 0.20) * fire * (pow(c, 40.0) * 0.26 + pow(c, 14.0) * 0.11 * smoothstep(0.30, 0.0, fd.y) + pow(c, 7.0) * 0.055);
	if (!AT_CUBEMAP_PASS && d.y > 0.0) {
		float out_ = (1.0 - cl) * smoothstep(0.10, 0.65, h) * (1.0 - 0.45 * clamp(fire, 0.0, 1.0) * pow(c, 3.0));
		vec3 p = d * 190.0; vec3 i = floor(p); float r = hash(i);
		col += mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.70), fract(r * 311.0)) * step(0.9955, r) * smoothstep(0.34, 0.0, length(fract(p) - 0.5)) * out_ * (0.35 + 1.3 * fract(r * 7919.0));
		vec3 p2 = d * 74.0; vec3 i2 = floor(p2); float r2 = hash(i2 + 9.0); col += vec3(1.0, 0.96, 0.88) * step(0.9975, r2) * smoothstep(0.17, 0.0, length(fract(p2) - 0.5)) * out_ * 2.6;
		// the moon, not much of it. Mars, if you know where to look
		vec3 md = normalize(vec3(-0.60, 0.50, -0.62)), sx = normalize(cross(md, vec3(0.0, 1.0, 0.0))), sy = cross(sx, md); vec2 m = vec2(dot(d, sx), dot(d, sy)) / 0.021; float ml = length(m);
		float disc = smoothstep(1.0, 0.94, ml) * step(0.0, dot(d, md)), lit = smoothstep(0.98, 1.06, length(m - vec2(-0.52, 0.16)));
		col = mix(col, vec3(0.055, 0.062, 0.090) + vec3(1.25, 1.18, 1.0) * lit * (0.78 + 0.4 * texture(macro, m * 0.16 + 0.4).g), disc); col += vec3(0.10, 0.11, 0.13) * exp(-ml * 0.55) * step(0.0, dot(d, md));
		vec3 mars = normalize(vec3(0.30, 0.46, -0.83)); col += vec3(1.5, 0.50, 0.22) * smoothstep(0.0034, 0.0010, length(d - mars));
	}
	if (d.y < 0.0) col = mix(col, vec3(0.020, 0.024, 0.030), smoothstep(0.0, -0.06, d.y));
	COLOR = col;
}
