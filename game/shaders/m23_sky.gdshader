shader_type sky;
#include "res://shaders/m23_dial.gdshaderinc"
uniform float turn = 1.0;                       // how far round the dial's got: the sky goes last, from the ground up
uniform float drift = 0.0;
// Off the Dial's three skies. A June noon over a harbour town; the lid that was on it afterwards; and
// the Martian sky: butterscotch by day, and at dusk a small white sun in a pool of blue while everything else goes to rust.
uniform vec3 sun = vec3(-0.7, 0.3, -0.6);
uniform float dusk = 0.0;
uniform float night = 0.0;
uniform float few = 0.0;                       // 1 = leave the big stars to somebody else
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float puffs(vec2 q) { return vfbm(q * 0.32 + drift) * 0.72 + vnz(q * 2.6 + drift * 3.0) * 0.28; }
// June 1923 has an evening, too: gold along the bottom, the clouds lit from under, then dark, with the sun gone and a moon where it was.
vec3 june(vec3 d, vec3 s, bool cube) {
	float h = max(d.y, 0.0), c = max(dot(d, s), 0.0);
	float ev = smoothstep(0.02, 0.45, dusk), nt = smoothstep(0.52, 1.0, dusk), way = 0.5 + 0.5 * dot(normalize(d.xz + 1e-4), normalize(s.xz + 1e-4));
	vec3 low = mix(mix(vec3(0.70, 0.76, 0.78), mix(vec3(0.62, 0.42, 0.44), vec3(1.05, 0.56, 0.26), way), ev), mix(vec3(0.050, 0.055, 0.105), vec3(0.20, 0.135, 0.15), way), nt);
	vec3 top = mix(mix(vec3(0.10, 0.235, 0.52), vec3(0.115, 0.16, 0.36), ev), vec3(0.012, 0.018, 0.052), nt);
	vec3 col = mix(low, top, 1.0 - exp(-h * mix(2.6, 3.4, ev)));
	col = mix(col, mix(vec3(0.95, 0.88, 0.74), vec3(1.15, 0.62, 0.30), ev), exp(-h * 9.0) * 0.55 * (1.0 - nt) * mix(1.0, way, ev));
	col += mix(vec3(1.0, 0.86, 0.62), vec3(1.0, 0.52, 0.24), ev) * (pow(c, 6.0) * mix(0.12, 0.26, ev) + pow(c, 60.0) * 0.4) * (1.0 - nt) + vec3(0.30, 0.34, 0.42) * pow(c, 90.0) * nt * 0.35;
	if (d.y > 0.015) {
		vec2 q = d.xz / (d.y + 0.16) * 2.6;
		float n = puffs(q), lit = puffs(q + s.xz * 0.28);
		float k = smoothstep(0.50, 0.62, n) * smoothstep(0.015, 0.16, d.y);
		vec3 dim = mix(mix(vec3(0.60, 0.63, 0.69), vec3(0.36, 0.27, 0.36), ev), vec3(0.022, 0.026, 0.055), nt), lt = mix(mix(vec3(1.12, 1.07, 0.98), mix(vec3(0.86, 0.52, 0.46), vec3(1.30, 0.66, 0.34), way), ev), vec3(0.105, 0.105, 0.15), nt);
		vec3 cl = mix(dim, lt, clamp(0.62 + (n - lit) * 5.0, 0.0, 1.0));
		cl = mix(cl, mix(vec3(0.88, 0.86, 0.82), low, ev), exp(-h * 5.0) * 0.6);
		if (!cube && nt > 0.0) {
			vec3 q3 = d * 150.0; vec3 i = floor(q3); float r = hash(i);
			col += vec3(0.95, 0.95, 1.0) * step(0.9955, r) * smoothstep(0.34, 0.0, length(fract(q3) - 0.5)) * smoothstep(0.03, 0.4, d.y) * nt * 1.6 * fract(r * 7919.0);
		}
		if (!cube) { col += mix(vec3(8.0, 7.4, 6.2), vec3(6.0, 3.6, 1.6), ev) * smoothstep(0.99975, 0.99990, c) * (1.0 - nt) + vec3(1.35, 1.32, 1.2) * smoothstep(0.99962, 0.99968, c) * nt; }
		col = mix(col, cl, k * mix(0.94, 0.80, nt));
	}
	return mix(col, mix(mix(vec3(0.78, 0.78, 0.74), vec3(0.62, 0.40, 0.30), ev), vec3(0.035, 0.036, 0.055), nt), smoothstep(0.0, -0.12, d.y));
}
vec3 lid(vec3 d, vec3 s) {
	float h = max(d.y, 0.0), c = max(dot(d, s), 0.0);
	vec2 q = d.xz / (h + 0.22) * 1.7;
	float n = vfbm(q * 0.3 + drift * 1.7), m = vfbm(q * 0.8 - drift + 5.0);
	vec3 col = mix(vec3(0.40, 0.375, 0.25), vec3(0.135, 0.135, 0.10), smoothstep(0.0, 0.75, h));
	col *= 0.62 + 0.85 * smoothstep(0.3, 0.72, n * 0.65 + m * 0.35);
	col += vec3(0.42, 0.37, 0.19) * (pow(c, 9.0) * 0.55 + pow(c, 220.0) * 1.1) * (0.45 + 0.9 * (1.0 - n));
	col = mix(col, vec3(0.43, 0.41, 0.27), exp(-h * 9.0) * 0.75);
	return mix(col, vec3(0.27, 0.255, 0.18), smoothstep(0.0, -0.2, d.y));
}
void sky() {
	vec3 d = EYEDIR; vec3 s = normalize(sun);
	float t_ = clamp(turn * 1.7 - max(d.y, 0.0) * 0.7 + (vnz(vec2(atan(d.x, d.z) * 6.0, d.y * 9.0)) - 0.5) * 0.25, 0.0, 1.0);
	vec3 on_ = mix(m23_from, m23_to, turn >= 1.0 ? 1.0 : smoothstep(0.35, 0.65, t_));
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
	col *= on_.z;
	if (on_.x > 0.003) { col += june(d, s, AT_CUBEMAP_PASS) * on_.x; }
	if (on_.y > 0.003) { col += lid(d, s) * on_.y; }
	COLOR = col;
}
