shader_type spatial;
render_mode specular_schlick_ggx;
// An eye, a metre across and scaled down: white, iris, pupil, and a wet curved front with the room in it. +z looks out.
uniform vec3 iris : source_color = vec3(0.6, 0.35, 0.12);
uniform vec3 ring : source_color = vec3(0.15, 0.07, 0.03);
uniform float size = 0.72;        // sine of the angle the iris covers
uniform float pupil = 0.45;       // of the iris
uniform float wide = 1.0;         // a grazer's pupil is wider than it is tall
varying vec3 d; varying vec3 look;
void vertex() {
	d = normalize(VERTEX);
	float bulge = smoothstep(size * 1.05, 0.0, length(d.xy)) * step(0.0, d.z);
	VERTEX += vec3(0.0, 0.0, 1.0) * bulge * 0.085;
	NORMAL = normalize(mix(d, vec3(d.xy * 1.35, d.z), bulge * 0.8));
	look = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}
void fragment() {
	vec3 n = normalize(d); vec3 v = normalize(look);
	float front = step(0.0, n.z);
	// the iris sits a little way behind the front of the eye
	vec2 p = n.xy - v.xy / max(0.35, v.z) * 0.11 * smoothstep(size * 1.1, size * 0.5, length(n.xy));
	float r = length(p) / size, a = atan(p.y, p.x);
	float px = fwidth(r) * 1.2 + 0.012;
	vec3 white = mix(vec3(0.90, 0.875, 0.83), vec3(0.74, 0.50, 0.42), smoothstep(0.55, 1.0, abs(n.x)) * 0.55 + smoothstep(0.75, 1.0, length(n.xy)) * 0.3);
	// fibres, running in to the middle
	float detail = 1.0-smoothstep(0.032,0.11,px);
	float f = 0.5 + 0.5 * sin(a * 41.0 + sin(a * 13.0) * 2.4 + r * 3.0);
	float f2 = 0.5 + 0.5 * sin(a * 23.0 - sin(a * 7.0) * 3.0 - r * 5.0);
	float lit = mix(0.62, 1.35, smoothstep(0.75, -0.75, p.y / size));                  // light through the top lands at the bottom
	vec3 col = iris * mix(0.62, 1.45, mix(0.5, f * 0.55 + f2 * 0.45, detail)) * lit;
	col = mix(iris * vec3(1.5, 1.25, 0.9) * lit, col, smoothstep(pupil + 0.02, pupil + 0.30, r));   // a brighter ruff round the pupil
	col = mix(col, ring, smoothstep(0.72, 0.98, r) * 0.92);
	vec2 q = p / size / vec2(wide, 1.0);
	float hole = smoothstep(pupil + px, pupil - px, length(q));
	col = mix(col, vec3(0.006, 0.004, 0.004), hole);
	float is = smoothstep(1.0 + px * 1.6, 1.0 - px * 1.6, r) * front;
	vec3 c = mix(white, col, is);
	// the lids and the socket keep the light off the edges
	float shade = smoothstep(1.0, 0.30, n.y) * smoothstep(-1.05, -0.45, n.y) * smoothstep(1.02, 0.55, length(n.xy));
	c *= mix(0.34, 1.0, shade);
	// a window, high on one side, and its smaller echo
	vec3 V = normalize(VIEW);
	vec3 h = reflect(-V, normalize(NORMAL));
	float glint = smoothstep(0.945, 0.965, dot(h, normalize(vec3(-0.50, 0.62, 0.62)))) + 0.35 * smoothstep(0.975, 0.99, dot(h, normalize(vec3(0.55, -0.42, 0.72))));
	glint *= smoothstep(1.35, 1.0, r) * front;
	ALBEDO = mix(c, vec3(1.0), clamp(glint, 0.0, 1.0));
	float pool = front * smoothstep(0.0,0.60,-n.y) * (1.0-smoothstep(0.7,1.0,r));
	EMISSION = vec3(0.24, 0.23, 0.215) * glint + iris * pool * 0.11;
	ROUGHNESS = 0.10; SPECULAR = 0.55;
}
