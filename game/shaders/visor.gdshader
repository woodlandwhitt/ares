shader_type canvas_item;
// The inside of a helmet: a rim, a little smear and dust at the edge, and what fear and thin air do to it.
uniform float strain = 0.0;
uniform float air = 1.0;
uniform float frame = 1.0;
uniform float lids = 0.0;           // 1 = eyes shut
uniform vec4 rim_color : source_color = vec4(0.055, 0.045, 0.04, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.72, 0.45, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float e = pow(pow(abs(p.x), 3.6) + pow(abs(p.y * 0.98), 3.6), 1.0 / 3.6);
	float pulse = 0.5 + 0.5 * sin(TIME * (3.0 + strain * 5.0));
	float edge = smoothstep(1.035, 1.075, e) * frame;
	float shade = smoothstep(0.62, 1.12, e) * (0.42 + strain * 0.4 + strain * pulse * 0.12) + smoothstep(0.25, 0.0, air) * smoothstep(0.2, 1.0, e) * 0.85;
	float glint = smoothstep(0.018, 0.0, abs(e - 1.022)) * smoothstep(0.2, -1.0, p.y + p.x * 0.4) * 0.45 * frame;
	float smear = smoothstep(0.55, 1.0, e) * smoothstep(0.52, 0.85, noise(p * vec2(3.0, 6.0) + 4.0)) * 0.05 * frame;
	float grit = step(0.9965, hash(floor(UV * vec2(420.0, 236.0)))) * smoothstep(0.7, 1.0, e) * 0.22 * frame;
	vec3 c = mix(vec3(0.0), rim_color.rgb, edge);
	float a = max(clamp(shade, 0.0, 0.96), edge);
	c += light.rgb * (glint + smear + grit);
	float lid = smoothstep(-0.03, 0.10, abs(p.y) - (1.0 - lids) * 1.45 * (1.0 - p.x * p.x * 0.42 * lids));
	c = mix(c, vec3(0.012, 0.006, 0.005), lid * step(0.001, lids));
	COLOR = vec4(c, clamp(max(a + glint + smear + grit, lid * step(0.001, lids)), 0.0, 1.0));
}
