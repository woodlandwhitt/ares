shader_type sky;
// The Martian sky: butterscotch by day, and at dusk a small white sun in a pool of blue while everything else goes to rust.
uniform vec3 sun = vec3(-0.7, 0.3, -0.6);
uniform float dusk = 0.0;
uniform float night = 0.0;
uniform float few = 0.0;                       // 1 = leave the big stars to somebody else
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR; vec3 s = normalize(sun);
	float h = max(d.y, 0.0), c = dot(d, s);
	vec3 top = mix(vec3(0.33, 0.205, 0.125), vec3(0.030, 0.026, 0.040), dusk), low = mix(vec3(0.72, 0.45, 0.255), vec3(0.235, 0.120, 0.075), dusk);
	vec3 col = mix(low, top, pow(h, mix(0.62, 0.42, dusk)));
	float st = texture(macro, vec2(atan(d.x, d.z) * 0.32, d.y * 2.2)).r - 0.5; col *= 1.0 + st * 0.22 * smoothstep(0.5, 0.0, h);
	float g = pow(max(c, 0.0), mix(9.0, 5.0, dusk)), core = pow(max(c, 0.0), 90.0);
	vec3 blue = mix(vec3(0.62, 0.62, 0.60), vec3(0.20, 0.36, 0.52), dusk);
	col = mix(col, blue * mix(1.0, 1.15, dusk), g * mix(0.35, 0.82, dusk) * smoothstep(-0.12, 0.05, d.y));
	col += mix(vec3(0.75, 0.72, 0.66), vec3(0.42, 0.62, 0.82), dusk) * core * mix(0.6, 1.0, dusk);
	col = mix(col, vec3(0.010, 0.013, 0.024) + vec3(0.030, 0.026, 0.030) * smoothstep(0.35, 0.0, h), night);
	if (!AT_CUBEMAP_PASS) {
		col += vec3(9.0, 8.8, 8.2) * smoothstep(0.999955, 0.999975, c) * mix(1.0, 0.7, dusk) * (1.0 - night);
		if (dusk > 0.2 && d.y > 0.0) {
			vec3 q = d * 210.0; vec3 i = floor(q); float r = hash(i); vec3 f = fract(q) - 0.5;
			col += vec3(0.9, 0.92, 1.0) * step(0.9965, r) * smoothstep(0.32, 0.0, length(f)) * smoothstep(0.12, 0.7, d.y) * (dusk - 0.2) * 1.4 * fract(r * 7919.0) * (1.0 + night * 1.6) * (1.0 - few * 0.72);
			vec3 q2 = d * 96.0; vec3 i2 = floor(q2); float r2 = hash(i2 + 5.0); col += vec3(1.0, 0.95, 0.86) * step(0.9975, r2) * smoothstep(0.20, 0.0, length(fract(q2) - 0.5)) * smoothstep(0.02, 0.2, d.y) * night * 2.4;
		}
		vec3 p = normalize(vec3(0.42 - fract(TIME * 0.0004) * 0.5, 0.62, -0.62)); float pm = length((d - p) * vec3(1.0, 1.25, 1.0));
		col = mix(col, vec3(0.42, 0.38, 0.34) * (0.55 + 0.9 * smoothstep(-0.006, 0.006, dot(d - p, s))), smoothstep(0.0068, 0.0060, pm) * mix(0.25, 0.9, dusk));
		vec3 dm = normalize(vec3(0.75, 0.42, -0.35)); col += vec3(0.8, 0.76, 0.7) * smoothstep(0.0022, 0.001, length(d - dm)) * mix(0.2, 0.8, dusk);
	}
	if (d.y < 0.0) col = mix(col, low * 0.7, smoothstep(0.0, -0.2, d.y));
	COLOR = col;
}
