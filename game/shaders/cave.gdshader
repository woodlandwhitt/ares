shader_type spatial;
render_mode ambient_light_disabled;
// The inside of a lava tube: dark rock in levels, and rust-coloured dust wherever dust could settle. Lit beforehand, like the ship.
#include "res://shaders/ship.gdshaderinc"
uniform sampler2D strata : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n0 = normalize(wn); vec3 w = pow(abs(n0), vec3(5.0)); w /= w.x + w.y + w.z;
	float dist = length(VERTEX), near = smoothstep(9.0, 1.5, dist);
	// three sides, two kinds of ground: most of the picture only needs one or two of them, so only those get looked up
	vec3 dx = dFdx(wp), dy = dFdy(wp);
	vec4 x = vec4(0.5), y = vec4(0.5), z = vec4(0.5), g = vec4(0.5), d = vec4(0.5);
	vec3 m = texture(macro, wp.xz * 0.045 + wp.y * 0.03).rgb;
	float sandy = COLOR.r * 1.25 + (m.g - 0.5) * 0.9 - 0.15;              // could it be dust here at all, or only dust?
	if (sandy < 1.02) {
		if (w.x > 0.04) x = textureGrad(strata, vec2(wp.z, -wp.y) * 0.17, vec2(dx.z, -dx.y) * 0.17, vec2(dy.z, -dy.y) * 0.17);
		if (w.y > 0.04) y = textureGrad(gravel, wp.xz * 0.21, dx.xz * 0.21, dy.xz * 0.21);
		if (w.z > 0.04) z = textureGrad(strata, vec2(wp.x, -wp.y) * 0.17, vec2(dx.x, -dx.y) * 0.17, vec2(dy.x, -dy.y) * 0.17);
	}
	if (sandy > 0.08) {
		d = textureGrad(dust, wp.xz * 0.50, dx.xz * 0.50, dy.xz * 0.50);
		if (dist < 22.0 && fine > 0.5) g = textureGrad(gravel, wp.xz * 0.62, dx.xz * 0.62, dy.xz * 0.62);
	}
	float b = x.b * w.x + y.b * w.y + z.b * w.z;
	vec3 N = n0 + (vec3(0.0, x.g * 2.0 - 1.0, x.r * 2.0 - 1.0) * w.x + vec3(y.r * 2.0 - 1.0, 0.0, 1.0 - y.g * 2.0) * w.y + vec3(z.r * 2.0 - 1.0, z.g * 2.0 - 1.0, 0.0) * w.z) * 0.95;
	vec3 rock = mix(vec3(0.105, 0.080, 0.072), vec3(0.235, 0.150, 0.112), smoothstep(0.30, 0.75, m.r * 0.6 + COLOR.g * 0.4)) * mix(0.45, 1.65, b);
	float k = clamp(COLOR.r * 1.25 + (m.g - 0.5) * 0.9 + (b - 0.5) * 0.5 - 0.15, 0.0, 1.0); k = smoothstep(0.35, 0.75, k);
	vec3 sand = mix(vec3(0.37, 0.185, 0.105), vec3(0.46, 0.25, 0.150), m.b) * mix(0.72, 1.28, d.b) * mix(1.0, mix(0.75, 1.2, g.b), 0.5);
	vec3 SN = n0 + vec3(d.r * 2.0 - 1.0 + (g.r * 2.0 - 1.0) * 0.5, 0.0, 1.0 - d.g * 2.0 + (1.0 - g.g * 2.0) * 0.5) * mix(0.35, 0.8, near);
	vec3 c = mix(rock, sand, k); N = normalize(mix(N, SN, k));
	float rough = mix(mix(0.86, 0.55, smoothstep(0.55, 0.85, m.g) * (1.0 - k)), 0.96, k);
	N = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); gn = NORMAL;
	vec4 l4 = texture(lightmap, UV2); vec3 l = l4.rgb * l4.a; l = l * l * 6.0 * flicker;
	lit = smoothstep(0.0, 0.03, dot(l, vec3(0.33)));
	ALBEDO = c; ROUGHNESS = rough; METALLIC = 0.0; SPECULAR = 0.4; NORMAL = N;
	EMISSION = c * l * exposure * mix(0.62, 1.12, b) + sheen(l * exposure, N, VIEW, rough, INV_VIEW_MATRIX) * 0.8;
}
