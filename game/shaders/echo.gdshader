shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Last Rounds: dust, standing the way people stood.
uniform float form = 0.0;             // 0 loose, 1 as sharp as it gets
uniform vec3 dust : source_color = vec3(0.44, 0.27, 0.18);
uniform float seed = 0.0;
uniform float counted = 0.0;
varying vec3 op;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() {
	op = VERTEX; vec3 q = VERTEX * 5.0 + seed; float k = clamp(1.25 - form * 1.6 + VERTEX.y * 0.20, 0.0, 1.0); k *= k;
	vec3 n = vec3(noise(q), noise(q + 17.0), noise(q + 41.0)) - 0.5;
	VERTEX += NORMAL * (0.10 * k + 0.004 * sin(TIME * 1.7 + q.y * 3.0)) + n * vec3(0.7, 0.35, 0.7) * k; VERTEX.y = mix(VERTEX.y, 0.02, k * 0.9);
}
void fragment() {
	float n = noise(op * 38.0 + vec3(0.0, -TIME * 0.35, 0.0) + seed) * 0.6 + noise(op * 90.0 + seed) * 0.4;
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float g = hash(floor(op * 210.0 + vec3(0.0, -TIME * 5.0, 0.0)));          // and it's always falling off them
	if (n * 0.72 + g * 0.42 > form * 0.93 - edge * 0.24 - smoothstep(0.35, 0.0, op.y) * 0.22) discard;
	ALBEDO = dust * mix(0.45, 1.25, n) * mix(0.7, 1.25, g); ROUGHNESS = 1.0; SPECULAR = 0.1;
	EMISSION = dust * (0.05 + 0.22 * edge) * form + vec3(0.9, 0.55, 0.3) * edge * counted * 0.35;
}
