shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// A planet from the outside: day, night, cloud, sea glint, and a thin line of air.
uniform sampler2D day : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D night : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D cloud : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec3 sun = vec3(-0.6, 0.45, -0.6);
uniform vec3 air : source_color = vec3(0.35, 0.6, 1.0);
uniform float air_amount = 1.0;
uniform float sea = 1.0;
uniform float detail = 0.0;
uniform float drift = 0.0;
varying vec3 wn; varying vec3 on;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { on = normalize(VERTEX); wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), s = normalize(sun), v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float l = dot(n, s); vec3 c = texture(day, UV).rgb;
	if (detail > 0.0) { vec3 u = on * 40.0; float f = noise(u) * 0.4 + noise(u * 2.7) * 0.3 + noise(u * 7.3) * 0.3; vec3 e = s * 0.12;
		float g = noise(u * 2.7 + e) - noise(u * 2.7 - e) + noise(u * 7.3 + e * 1.5) - noise(u * 7.3 - e * 1.5); c *= mix(1.0, 0.74 + 0.52 * f - g * 0.55, detail); }
	float cl = texture(cloud, UV + vec2(drift, 0.0)).r, sh = texture(cloud, UV + vec2(drift + 0.004, 0.003)).r;
	float wet = smoothstep(0.02, 0.10, c.b - c.r * 0.9) * sea;
	vec3 h = normalize(s + v); float glint = pow(max(dot(n, h), 0.0), 70.0) * wet * (1.0 - cl);
	c *= 1.0 - sh * 0.45; c = mix(c, vec3(0.95), cl);
	float lit = smoothstep(-0.10, 0.22, l) * (0.25 + 0.85 * max(l, 0.0));
	vec3 o = c * lit * mix(2.1, 1.35, detail) + glint * vec3(1.0, 0.9, 0.7) * 0.7 + texture(night, UV).rgb * smoothstep(0.05, -0.18, l) * 0.9 * (1.0 - cl * 0.7);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0); o += air * rim * air_amount * smoothstep(-0.25, 0.35, l) * 1.1; o += vec3(1.0, 0.45, 0.2) * smoothstep(0.16, 0.0, abs(l - 0.02)) * 0.10 * air_amount;
	ALBEDO = o;
}
