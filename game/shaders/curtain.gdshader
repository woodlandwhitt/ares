shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A curtain with a kitchen behind it.
uniform vec3 color : source_color = vec3(1.0, 0.66, 0.26);
uniform float glow = 1.0;
uniform float flip = 0.0;
uniform float lit = 1.0;
void fragment() { float x = mix(1.0 - UV.x, UV.x, flip), y = UV.y; float edge = 0.98 - 0.30 * smoothstep(0.0, 0.55, y) * smoothstep(1.35, 0.55, y); if (x > edge) discard; float f = 0.5 + 0.5 * sin((x / edge) * 34.0 + sin(y * 3.0) * 0.6), hem = smoothstep(0.95, 0.965, y) - smoothstep(0.975, 0.99, y);
	vec3 c = color * mix(0.34, 1.0, f * f) * mix(1.15, 0.72, y); c *= 1.0 - 0.4 * hem; ALBEDO = c * glow * lit; }
