shader_type canvas_item;
// Under a parachute. It got him.
uniform float amount = 0.0;
uniform vec2 pull = vec2(0.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.2, 1.0) + pull * 0.3; vec2 c = p - vec2(0.25, -0.35);
	float a = atan(c.y, c.x), r = length(c); float w = noise(p * 3.0 + TIME * 0.25) - 0.5; float g = fract((a + w * 0.5) * 16.0 / 6.2832 * 0.5) ;
	vec3 col = g < 0.5 ? vec3(0.86, 0.36, 0.13) : vec3(0.92, 0.86, 0.74);
	float fold = sin(p.x * 13.0 + w * 9.0 + sin(p.y * 7.0 + TIME * 0.6) * 1.4) * 0.5 + 0.5; float seam = smoothstep(0.02, 0.0, min(abs(g - 0.5), min(g, 1.0 - g)));
	col *= mix(0.32, 0.86, fold) * (1.0 - seam * 0.45); col *= 0.55 + 0.75 * smoothstep(1.1, 0.0, length(p));
	float hole = smoothstep(amount * 1.5 - 0.15, amount * 1.5 + 0.02, r * 0.8 + noise(p * 5.0) * 0.16);
	COLOR = vec4(col, (1.0 - hole) * step(0.01, amount));
}
