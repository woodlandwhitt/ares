shader_type spatial;
render_mode cull_disabled;
// Orange, with a thumb on it. There's hardly any air, so it hangs about more than it flies.
varying float v_;
void vertex() { float k = UV.x; vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float t = TIME * 2.1 + w.x; VERTEX.z += sin(k * 5.0 - t) * 0.085 * k + sin(k * 9.0 - t * 1.7) * 0.03 * k; VERTEX.y -= k * k * 0.10; v_ = cos(k * 5.0 - t) * k; }
float box(vec2 p, vec2 c, vec2 s) { vec2 d = abs(p - c) - s; return step(max(d.x, d.y), 0.0); }
void fragment() {
	vec2 u = vec2(FRONT_FACING ? UV.x : 1.0 - UV.x, UV.y) * vec2(1.6, 1.0); vec3 c = vec3(0.72, 0.13, 0.025);
	c = mix(c, vec3(0.80, 0.72, 0.54), step(0.90, UV.y) + step(UV.y, 0.10));
	vec2 q = vec2(u.x, u.y); float t = box(q, vec2(0.86, 0.60), vec2(0.17, 0.15)); t = max(t, box(vec2(q.x + (q.y - 0.4) * 0.35, q.y), vec2(0.80, 0.36), vec2(0.055, 0.13))); t = max(t, box(q, vec2(0.60, 0.60), vec2(0.045, 0.15)));
	c = mix(c, vec3(0.80, 0.72, 0.54), t); ALBEDO = c * (0.86 + 0.22 * v_); ROUGHNESS = 0.95; BACKLIGHT = c * 0.6; NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
