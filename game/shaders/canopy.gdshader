shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// A parachute, being a roof. The sun comes through it, and the wind won't leave it alone.
uniform float gust = 1.0;
varying float hem;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	hem = UV.y;
	float a = sin(UV.y * 3.14159);                         // the middle of each panel moves; the ends are tied
	float w = sin(VERTEX.x * 1.3 + TIME * 2.1) * 0.6 + sin(VERTEX.z * 2.3 - TIME * 3.3) * 0.4;
	VERTEX += NORMAL * w * a * 0.05 * gust;
}
void fragment() {
	float g = UV.x * 21.0;
	bool lit = mod(floor(g), 3.0) < 1.0;
	vec3 c = lit ? vec3(0.78, 0.27, 0.08) : vec3(0.80, 0.74, 0.62);
	float seam = smoothstep(0.035, 0.0, min(fract(g), 1.0 - fract(g)));
	vec2 w = vec2(UV.x * 1500.0, UV.y * 420.0);
	float rip = smoothstep(0.94, 1.0, max(fract(w.x * 0.1), fract(w.y * 0.1)));
	float dust = noise(vec2(UV.x * 38.0, UV.y * 9.0)) * noise(vec2(UV.x * 140.0, UV.y * 30.0));
	c *= 1.0 - seam * 0.4 - rip * 0.06;
	c = mix(c, vec3(0.46, 0.25, 0.14), clamp(dust * 0.9 + smoothstep(0.55, 1.0, hem) * 0.25, 0.0, 0.75));
	if (hem > 0.985) { c = vec3(0.55, 0.45, 0.33); }
	ALBEDO = c;
	ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	BACKLIGHT = c * 0.62 * (1.0 - seam * 0.7);
}
