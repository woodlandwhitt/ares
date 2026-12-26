shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Somebody's sheets. Pegged along the top; the rest of them does as it likes, and the light comes through.
uniform vec3 color : source_color = vec3(0.86, 0.85, 0.80);
uniform float stripes = 0.0;
uniform float wave = -99.0;
uniform float gale = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = UV.y, t = TIME * 1.4 + w.x * 0.9; float hit = smoothstep(2.4, 0.0, abs(w.z - wave)) + gale;
	float a = sin(t + h * 1.7) * 0.055 + sin(t * 1.7 + w.x * 2.1) * 0.03 + hit * (0.30 + 0.13 * sin(TIME * 9.0 + w.x * 3.0 + h * 2.0)); VERTEX.z += a * h * h; VERTEX.y += a * a * h * 0.6;
	NORMAL = normalize(NORMAL + vec3(0.18 * cos(w.x * 7.0 + h * 1.2), 0.0, 0.0));
}
void fragment() { vec3 c = color; if (stripes > 0.5) c = mix(c, vec3(0.62, 0.13, 0.08), step(0.5, fract(UV.y * 9.0)) * step(0.02, UV.y)); float fold = 0.90 + 0.10 * sin(UV.x * 46.0 + sin(UV.y * 5.0) * 1.5); ALBEDO = c * fold; ROUGHNESS = 1.0; BACKLIGHT = c * 0.75; NORMAL = FRONT_FACING ? NORMAL : -NORMAL; }
