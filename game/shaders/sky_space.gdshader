shader_type sky;
render_mode disable_fog;
// From a launch pad to nowhere: a blue morning, the edge of the air, then stars.
uniform float height = 0.0;          // 0 on the pad, 1 in space
uniform float rush = 0.0;            // how fast cloud goes past
uniform float fire = 0.0;            // coming in hot
uniform vec3 sun = vec3(-0.6, 0.45, -0.6);
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void sky() {
	vec3 d = EYEDIR; vec3 s = normalize(sun); float sd = max(dot(d, s), 0.0);
	// the ship points up, so "forward" is the zenith
	float z = clamp(-d.z * 0.5 + 0.5, 0.0, 1.0);
	vec3 day = mix(vec3(0.62, 0.74, 0.86), vec3(0.10, 0.27, 0.62), pow(z, 0.8));
	vec3 c = mix(day, vec3(0.012, 0.03, 0.10), smoothstep(0.25, 0.7, height)) * (1.0 - smoothstep(0.62, 1.0, height));
	float cl = noise(vec3(d.xy / max(0.25, abs(d.z) + 0.3) * 2.2, TIME * 0.0) + vec3(0, 0, rush)) * 0.6 + noise(vec3(d.xy * 7.0, rush * 2.0)) * 0.4;
	c = mix(c, vec3(0.92, 0.94, 0.97), smoothstep(0.42, 0.78, cl) * smoothstep(0.02, 0.10, height) * (1.0 - smoothstep(0.24, 0.42, height)));
	c += vec3(1.0, 0.93, 0.8) * (pow(sd, 1400.0) * 14.0 + pow(sd, 60.0) * 0.35 * (1.0 - height * 0.6));
	vec3 q = d * 160.0, i = floor(q); float h = hash(i); vec3 o = vec3(hash(i + 7.0), hash(i + 19.0), hash(i + 31.0)) * 0.6 + 0.2;
	float st = smoothstep(0.16, 0.0, length(fract(q) - o)) * step(0.985, h) * (0.4 + 2.6 * pow(hash(i + 3.0), 6.0));
	float band = noise(d * 3.0 + 4.0) * exp(-pow(dot(d, normalize(vec3(0.4, 0.8, 0.3))) * 3.2, 2.0));
	c += (st * mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.7), hash(i + 11.0)) + vec3(0.030, 0.028, 0.040) * band) * smoothstep(0.6, 1.0, height);
	float fl = noise(vec3(d.xy * 5.0, TIME * 9.0)) * 0.6 + noise(vec3(d.xy * 13.0, TIME * 21.0)) * 0.4;
	c += fire * mix(vec3(1.6, 0.30, 0.04), vec3(2.4, 1.5, 0.6), smoothstep(0.45, 0.8, fl)) * smoothstep(0.25, 0.75, fl);
	COLOR = c;
}
