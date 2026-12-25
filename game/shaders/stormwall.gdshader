shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A dust storm, a long way off and then not. u goes along the front, v goes up it. The sun's behind it, so it's lit round its edges.
uniform sampler2D storm : filter_linear_mipmap, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float amount = 1.0;
uniform float near = 0.0;
uniform vec3 air : source_color = vec3(0.43, 0.255, 0.155);
uniform float inside = 0.0;                 // how much of it's already between you and the rest of it
uniform float across = 3.0;               // how many times the picture goes along it
vec4 roll(vec2 uv, float k, float seed) { return texture(storm, vec2(uv.x + seed, 1.0 - uv.y) + vec2(0.0, 1.0) * 0.0 + (vec2(0.35, 1.0) * k * 0.020)); }
void fragment() {
	vec2 uv = vec2((UV.x - 0.5) * across + 0.37, UV.y);
	uv += (texture(macro, uv * 0.10 + vec2(TIME * 0.0007, -TIME * 0.0011), 5.0).rg - 0.5) * vec2(0.03, 0.03);
	// it boils: the same puffs climb a little, and are swapped for themselves lower down
	float t = TIME * 0.055, p0 = fract(t), p1 = fract(t + 0.5), w = abs(p0 * 2.0 - 1.0);
	vec4 s = mix(roll(uv, p0 - 0.5, 0.0), roll(uv, p1 - 0.5, 0.0), w);
	if (uv.y > 0.985) s.a = 0.0;
	vec2 n = vec2(s.r, s.g) * 2.0 - 1.0; float nz = sqrt(max(0.0, 1.0 - dot(n, n)));
	vec2 to = vec2((0.5 - UV.x) * 7.0, 0.40 - UV.y); to /= length(to) + 0.08;
	float sunny = exp(-pow((UV.x - 0.5) * 5.4, 2.0)), up = UV.y, deep = smoothstep(0.10, 0.95, s.b);
	float edge = max(dot(n, to), 0.0) * pow(1.0 - nz, 1.4) * (0.3 + 0.7 * up) * (0.3 + 0.7 * deep);
	vec3 col = mix(vec3(0.020, 0.011, 0.009), vec3(0.082, 0.045, 0.031), deep) * (0.45 + 1.0 * clamp(n.y * 0.6 + 0.45, 0.0, 1.0) * (0.35 + 0.65 * up));
	col += mix(vec3(0.17, 0.105, 0.075), vec3(0.52, 0.60, 0.66), sunny) * edge * 1.5;
	col += mix(vec3(0.06, 0.04, 0.03), vec3(0.34, 0.41, 0.47), sunny) * (1.0 - s.a) * s.a * 2.4 * smoothstep(0.45, 0.75, up);
	col += vec3(0.05, 0.065, 0.08) * sunny * up;
	col = mix(col, mix(vec3(0.075, 0.046, 0.036), vec3(0.12, 0.115, 0.12), sunny), smoothstep(0.42, 0.0, up) * 0.8);
	ALBEDO = mix(col * mix(1.0, 0.75, near), air, inside);
	ALPHA = s.a * amount * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
}
