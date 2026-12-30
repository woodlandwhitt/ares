// Off the Dial: one town on three stations. x is WMRD, Meridian in June 1923; y is Meridian Free Radio, the same street
// in Ashfall, long after; z is Mars. Turning the dial sends a ring out from Buttons across the whole town: inside it's
// the new station, outside it's still the old one, and along the edge of it there's static.
#include "res://shaders/m23_noise.gdshaderinc"
global uniform vec3 m23_from;
global uniform vec3 m23_to;
global uniform vec4 m23_wave;            // where it started, and how far it's got
global uniform float m23_eve;             // how late it is: the lamps come on in 1923
float dial_far(vec3 p) { return distance(p, m23_wave.xyz) + (gn(p.xz * 1.9 + p.y * 1.3) - 0.5) * 2.6; }
vec3 dial_at(vec3 p) { return mix(m23_to, m23_from, smoothstep(m23_wave.w - 0.7, m23_wave.w, dial_far(p))); }
// The avenue's lamps, every sixteen metres up both sides, on whatever's near them. Worked out rather than lit: that's
// sixteen lamps, and a phone hardly notices.
vec3 street_lamps(vec3 p, vec3 n) {
	if (m23_eve < 0.2 || abs(p.x) > 18.0 || p.z < -88.0 || p.z > 56.0) { return vec3(0.0); }
	float o = 0.0;
	for (int s = 0; s < 2; s++) {
		float z0 = s == 0 ? -76.0 : -68.0;
		vec3 d = vec3(s == 0 ? -6.2 : 6.2, 4.55, z0 + 16.0 * clamp(floor((p.z - z0) / 16.0 + 0.5), 0.0, 7.0)) - p;
		float r2 = dot(d, d);
		o += clamp(dot(n, d) / sqrt(r2 + 0.01) * 0.85 + 0.15, 0.0, 1.0) / (1.0 + r2 * 0.12);
	}
	return vec3(1.0, 0.63, 0.30) * o * 2.9 * smoothstep(0.2, 0.45, m23_eve) * dial_at(p).x;
}
// the static on the edge of the ring
vec3 dial_static(vec3 p) {
	float d = dial_far(p) - m23_wave.w;
	float k = smoothstep(1.5, 0.0, abs(d));
	if (k < 0.004) { return vec3(0.0); }
	float n = nz_hash1(floor(vec2(p.x + p.z * 0.71, p.y + p.z * 0.37) * 16.0) + floor(TIME * 24.0));
	return mix(vec3(1.0, 0.62, 0.3), vec3(0.85, 0.92, 1.0), n) * k * k * (0.25 + 1.6 * step(0.62, n));
}
// how much of a building's still standing afterwards, where p is: whole streets came down, and others only lost their
// chimneys. It breaks in steps, the way brick does
float ruin_top(vec3 p) {
	float h = 5.0 + 27.0 * smoothstep(0.36, 0.66, gn(p.xz * 0.043 + 31.7)) + 5.0 * (gn(p.xz * 0.21 + 7.0) - 0.5) + 2.2 * (gn(p.xz * 1.1 + 3.0) - 0.5);
	return floor(h / 0.24) * 0.24 + 0.12 * step(0.5, fract((p.x + p.z) * 2.1));
}
bool fallen(vec3 p) {
	if (p.y < 4.6) { return false; }
	if (p.y > ruin_top(p)) { return true; }
	return gfbm(vec2(p.x + p.z * 0.93, p.y * 1.2) * 0.13 + 21.0, 4) > 0.605 + 0.6 * smoothstep(7.0, 4.6, p.y);
}
// ---- Mars: red dust settles on what faces up, drifts against the foot of every wall, and greys the paint everywhere
vec3 mars_dust(vec3 c, vec3 p, vec3 n, float much, inout float ro) {
	float up = clamp(n.y, 0.0, 1.0);
	float drift = (1.0 - smoothstep(0.0, 0.7 + 1.1 * gn(p.xz * 0.6), p.y)) * (1.0 - up);
	float film = smoothstep(0.32, 0.75, gfbm(vec2(p.x + p.z, p.y * 0.8) * 0.13, 4)) * (1.0 - up);
	// where it lies deep on the flat, and where the wind keeps a patch of it clear
	float lie = up * (0.62 + 0.75 * smoothstep(0.36, 0.56, gn(p.xz * 0.23 + 4.0) * 0.7 + gn(p.xz * 1.7) * 0.3));
	float k = clamp(much * (0.24 + 0.42 * film) * (1.0 - up) + (0.45 + much) * lie * step(0.001, much) + drift * 0.9 * step(0.001, much), 0.0, 0.97);
	vec3 sand_ = mix(vec3(0.41, 0.185, 0.095), vec3(0.64, 0.355, 0.21), gn(p.xz * 0.9) * 0.6 + gn(p.xz * 2.7) * 0.4);
	ro = mix(ro, 0.96, k);
	return mix(c, sand_ * (0.82 + 0.36 * gn(p.xz * 19.0)), k);
}
// ---- Ashfall: the colour's gone out of it. Soot down from every ledge, the render off in sheets, cracks, and grey ash
// lying on whatever's flat
vec3 ash_fall(vec3 c, vec3 p, vec3 n, inout float ro) {
	float up = clamp(n.y, 0.0, 1.0), wall = 1.0 - up;
	vec2 q = up > 0.7 ? p.xz : vec2(abs(n.x) > abs(n.z) ? p.z : p.x, p.y);
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 a = mix(c, vec3(g), 0.6) * vec3(0.66, 0.67, 0.55);
	a *= 1.0 - 0.62 * wall * smoothstep(0.42, 0.78, gn(vec2(q.x * 1.9, q.y * 0.17) + 9.0));
	float off = smoothstep(0.53, 0.6, gfbm(q * 0.17 + 3.0, 4) + 0.1 * (gn(q * 2.3) - 0.5));
	a = mix(a, vec3(0.115, 0.1, 0.085) * (0.6 + 0.8 * gn(q * vec2(2.2, 7.0))), off * wall * 0.85);
	float cr = clamp(gn_line(q * 0.42 + 17.0, 0.012) + 0.7 * gn_line(q * 1.15 + 3.0, 0.009), 0.0, 1.0);
	a *= 1.0 - 0.75 * cr;
	float lie = up * smoothstep(0.3, 0.6, gn(p.xz * 0.45) * 0.6 + gn(p.xz * 2.1) * 0.4) * 0.85 + wall * 0.7 * (1.0 - smoothstep(0.0, 0.5 + gn(p.xz * 0.8), p.y));
	a = mix(a, vec3(0.25, 0.245, 0.215) * (0.75 + 0.5 * gn(p.xz * 13.0)), lie);
	ro = mix(ro, 0.97, 0.9);
	return a;
}
// what a surface looks like on the station it's on. much: how much of Mars this sort of thing collects
vec3 weather(vec3 c, vec3 p, vec3 n, float much, inout float ro) {
	vec3 w = dial_at(p);
	vec3 o = c * w.x;
	if (w.y > 0.003) { o += ash_fall(c, p, n, ro) * w.y; }
	if (w.z > 0.003) { o += mars_dust(c, p, n, much, ro) * w.z; }
	return o;
}
