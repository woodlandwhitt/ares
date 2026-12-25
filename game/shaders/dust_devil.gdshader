shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// It's dancing. It doesn't know anyone's looking.
// One upright card that always faces you, with a funnel of dust worked out on it: a hollow, twisting column, so it's thickest where you look along its sides.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec3 low : source_color = vec3(0.62, 0.38, 0.26);
uniform vec3 high : source_color = vec3(0.86, 0.72, 0.64);
varying vec2 q;                                  // metres: across, and up
const float TALL = 40.0;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, e = INV_VIEW_MATRIX[3].xyz - o;
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), e));
	q = vec2((UV.x - 0.5) * 34.0, (1.0 - UV.y) * TALL);
	VERTEX = r * q.x + vec3(0.0, q.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + VERTEX, 1.0);
}
// How much dust there is along one line of sight, for a tube `r` wide whose wall is soft
float tube(float x, float r, float h, float turn, float t) {
	float s = clamp(x / r, -1.0, 1.0), a = asin(s) * 0.31831, w = 1.0 / max(0.34, sqrt(1.0 - s * s));
	float y = h * 0.045;
	// the near wall goes one way and the far wall goes the other, and both of them climb
	float f = texture(macro, vec2(a * 0.5 - t * turn + y * 1.1, y * 0.55 - t * 0.09)).r * 0.6 + texture(macro, vec2(a * 1.3 - t * turn * 2.1 + y * 2.3, y * 1.7 - t * 0.21)).g * 0.4;
	float b = texture(macro, vec2(0.37 - a * 0.5 - t * turn + y * 1.1, y * 0.55 - t * 0.09 + 0.4)).r;
	float d = mix(0.30, 1.0, smoothstep(0.28, 0.80, f)) + 0.55 * mix(0.25, 1.0, smoothstep(0.32, 0.82, b));
	return d * w * smoothstep(1.0, 0.80, abs(x) / r);
}
void fragment() {
	float t = TIME, h = q.y / TALL;
	float bend = (sin(t * 0.7 + h * 3.0) * 1.8 + sin(t * 1.9 + h * 7.0) * 0.45) * h + sin(t * 0.31 + h * 5.0) * 0.5 * h;
	float x = q.x - bend, r = 0.80 + 1.9 * h + 6.2 * h * h;
	float rag = texture(macro, vec2(q.x * 0.03 - t * 0.12, h * 2.0 - t * 0.16)).b - 0.5;
	r *= 1.0 + rag * 0.55;
	float a = tube(x, r, q.y, 0.42, t) * 0.62 + tube(x * 1.15, r * 0.52, q.y + 9.0, 0.75, t) * 0.55 * smoothstep(0.75, 0.2, h);
	a *= smoothstep(1.0, 0.50, h + rag * 0.35) * mix(1.0, 0.72, h);
	// and a skirt of it, where it meets the ground
	vec2 k = vec2(q.x / 5.2, q.y / 2.6);
	float skirt = exp(-dot(k, k) * 1.6) * (0.35 + 0.9 * texture(macro, vec2(q.x * 0.045 - t * 0.33, q.y * 0.09 - t * 0.07)).r);
	a = 1.0 - exp(-(a * 1.9 + skirt * 1.9));
	float sun = clamp(0.55 + 0.45 * x / max(r, 0.5), 0.0, 1.0);          // it's lit from one side
	ALBEDO = mix(low, high, clamp(h * 0.8 + 0.12, 0.0, 1.0)) * mix(0.62, 1.12, sun) * (0.85 + 0.35 * rag);
	ALPHA = a * 0.88 * smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
}
