shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// The line it leaves behind it. UV.y is when that bit of sky was gone through; everything else follows from how long ago that was.
uniform sampler2D puff : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float bright = 1.0;
varying float age; varying float high; varying float wide;
void vertex() {
	age = now - UV.y; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; high = w.y; vec3 along = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vec3 side = normalize(cross(along, normalize(v)));
	float a = max(age, 0.0); wide = 4.0 + 13.0 * sqrt(a) + a * 1.5; w.x += (sin(high * 0.011 + 1.0) * 1.1 + sin(high * 0.031) * 0.45) * a; w.z += cos(high * 0.017) * 0.6 * a;
	v = (VIEW_MATRIX * vec4(w, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(v + side * (UV.x * 2.0 - 1.0) * wide, 1.0);
}
void fragment() {
	if (age < 0.0) discard;
	float x = UV.x * 2.0 - 1.0, L = high * 0.0031; vec2 q = vec2(UV.x * 0.62, L); float n = texture(puff, q + vec2(0.13, -age * 0.004)).r * 0.55 + texture(puff, q * 2.3 + vec2(0.4, age * 0.007)).g * 0.30 + texture(puff, q * 5.1).b * 0.15;
	float edge = 1.0 - abs(x) * (0.92 + 0.35 * (0.5 - n)); float a = smoothstep(0.04, 0.55, edge + (n - 0.5) * 0.9 * smoothstep(0.5, 6.0, age)) * smoothstep(0.0, 0.25, age);
	float hot = exp(-age * 0.95); vec3 dark = vec3(0.060, 0.068, 0.105), sun = mix(vec3(0.95, 0.52, 0.30), vec3(0.92, 0.90, 0.95), smoothstep(900.0, 2300.0, high));       // down here it's night. Up there it isn't, yet
	float day = smoothstep(260.0, 1000.0, high); vec3 c = mix(dark, sun, day) * (0.55 + 0.75 * n) * (0.75 + 0.35 * x); c += vec3(1.0, 0.45, 0.14) * hot * 1.9 * (0.5 + n) + vec3(1.0, 0.46, 0.17) * bright * 0.34 * exp(-age * 0.22) * (1.0 - day);
	ALBEDO = c; ALPHA = clamp(a * mix(0.80, 0.62, day) * exp(-max(age - 9.0, 0.0) * 0.022) * (0.72 + 0.5 * n), 0.0, 1.0);
}
