shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// What it's standing on. UV.y runs from the rocket to the tip.
uniform sampler2D puff : filter_linear_mipmap, repeat_enable;
uniform float power = 0.0;
void fragment() { float x = UV.x * 2.0 - 1.0, y = UV.y; float n = texture(puff, vec2(UV.x * 0.7, y * 0.55 - TIME * 1.15)).r * 0.6 + texture(puff, vec2(UV.x * 1.6 + 0.3, y * 1.2 - TIME * 1.9)).g * 0.4; float w = mix(0.36, 0.92, smoothstep(0.0, 0.45, y)) * smoothstep(1.05, 0.35, y + (n - 0.5) * 0.35); float d = abs(x) / max(w, 0.02);
	float core = smoothstep(1.0, 0.0, d * 1.9 + y * 0.8), body = smoothstep(1.0, 0.1, d + (n - 0.5) * 0.5); ALBEDO = (vec3(1.0, 0.95, 0.82) * core * 5.0 + vec3(1.0, 0.44, 0.12) * body * 2.1 * (1.0 - y * 0.6)) * power; ALPHA = 1.0; }
