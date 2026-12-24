shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Turkey vulture: black-brown on top with a bronze sheen, silver underneath, and every feather with its own shaft and barbs.
uniform float lift = 0.0;        // how hard the air's pushing up on it
uniform float flutter = 0.0;
uniform float flip = 0.0;        // the left wing is the right one mirrored, which turns its faces inside out
varying vec4 vc; varying float under;
void vertex() {
	vc = COLOR;
	float t = COLOR.a;
	VERTEX.y += lift * t * t * (0.10 + 0.20 * COLOR.g);
	VERTEX.y += sin(TIME * (31.0 + COLOR.b * 13.0) + COLOR.b * 40.0) * flutter * t * t * 0.022;
	VERTEX.x += sin(TIME * (23.0 + COLOR.b * 9.0) + COLOR.b * 21.0) * flutter * t * t * 0.010;
}
void fragment() {
	float u = UV.x, v = UV.y;
	bool below = FRONT_FACING != (flip > 0.5);
	if (flip > 0.5) NORMAL = -NORMAL;
	vec3 top = mix(vec3(0.040, 0.026, 0.021), vec3(0.115, 0.072, 0.050), smoothstep(0.2, 0.75, vc.r));
	top *= mix(0.75, 1.3, vc.b);
	top = mix(top, vec3(0.27, 0.185, 0.125), smoothstep(0.62, 1.0, v) * 0.55 * step(0.2, vc.r));        // worn pale at the tips
	vec3 silver = vec3(0.34, 0.325, 0.31) * mix(0.8, 1.1, vc.b);
	vec3 c = below && vc.r < 0.30 ? silver : top;
	float s = abs(u - 0.38);
	float shaft = smoothstep(0.030, 0.010, s) * smoothstep(1.0, 0.85, v) * step(vc.r, 0.9);
	c = mix(c, below ? vec3(0.55, 0.50, 0.44) : vec3(0.17, 0.115, 0.085), shaft);
	// barbs run out and forward from the shaft, and part here and there
	float barb = sin((v * 95.0 - s * 62.0) * 2.0);
	float fine = smoothstep(9.0, 0.8, length(VERTEX));
	c *= 1.0 + barb * 0.09 * fine;
	float split = smoothstep(0.985, 1.0, sin(v * 21.0 - s * 13.0 + vc.b * 37.0)) * smoothstep(0.12, 0.40, s) * step(vc.r, 0.9);
	c *= 1.0 - split * 0.55;
	if (vc.r > 0.9) {                                  // small feathers, laid like tiles
		vec2 q = vec2(u * 26.0, v * 24.0); float row = floor(q.y); q.x += 0.5 * mod(row, 2.0); vec2 f = fract(q) - vec2(0.5, 0.0);
		float tile = length(vec2(f.x * 1.1, f.y - 0.15)), n = fract(sin(dot(vec2(floor(q.x), row), vec2(12.99, 78.23))) * 43758.5);
		c = mix(vec3(0.050, 0.033, 0.027), vec3(0.105, 0.068, 0.050), n) * mix(1.15, 0.45, smoothstep(0.45, 0.72, tile)) + vec3(0.035, 0.022, 0.015) * smoothstep(0.08, 0.02, abs(tile - 0.50));
	}
	float edge = smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.95, u);
	c *= mix(0.62, 1.0, edge);
	ALBEDO = c;
	ROUGHNESS = below ? 0.62 : 0.46; SPECULAR = 0.42;
	NORMAL = normalize(NORMAL + vec3(barb * 0.05 * fine, 0.0, 0.0));
	BACKLIGHT = vec3(0.10, 0.055, 0.030) * step(vc.r, 0.3);
	RIM = 0.35; RIM_TINT = 0.6;
}
