shader_type canvas_item;
// Kepler's map: drawn where somebody's been, and blank paper where nobody has.
uniform sampler2D map : filter_linear_mipmap, repeat_disable;
uniform sampler2D blank : filter_linear, repeat_enable;
uniform vec2 mid = vec2(0.5);
uniform vec2 view = vec2(1.0);
uniform vec3 seen[24];
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = mid + (UV - 0.5) * view; float k = 0.0; float rough = (n(p * 38.0) - 0.5) * 0.035 + (n(p * 110.0) - 0.5) * 0.012;
	for (int i = 0; i < 24; i++) k = max(k, smoothstep(seen[i].z, seen[i].z * 0.86, distance(p, seen[i].xy) + rough));
	vec3 b = texture(blank, p).rgb; vec2 g = abs(fract(p * 16.0) - 0.5); float grid = smoothstep(0.490, 0.498, max(g.x, g.y)); b = mix(b, b * vec3(0.80, 0.86, 0.92), grid * 0.35);
	vec3 c = mix(b, texture(map, p).rgb, k); float e = min(min(UV.x, 1.0 - UV.x) * view.x / view.y, min(UV.y, 1.0 - UV.y)); c *= mix(0.72, 1.0, smoothstep(0.0, 0.05, e));
	COLOR = vec4(c, 1.0);
}
