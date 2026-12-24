// Painted steel inside a dead ship. The light was worked out beforehand and is stored; live lights only add shine and the
// bumps' own light and dark, except the helmet lamp, which lights things properly.
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.5;
uniform float gloss = 0.0;
uniform float bump = 1.0;
uniform float exposure = 5.0;
uniform vec2 power = vec2(0.0);
uniform float flicker = 1.0;
uniform vec3 high_bay = vec3(1.0, 0.80, 0.55);      // the colour of the switched lights
uniform float age = 1.0;                           // 1 = thirty years on Mars, 0 = left the factory this morning
varying vec3 gn; varying vec3 wp; varying float lit;
void surface_(vec2 uv, vec3 paint, float w, vec3 n0, vec3 t0, vec3 b0, mat4 inv_view, out vec3 c, out float rough, out float metal, out vec3 N) {
	vec4 p = texture(detail, uv * tile), r = texture(rust, uv * 0.31 + 0.2);
	vec3 m = texture(macro, uv * 0.085).rgb;
	float chip = smoothstep(0.70, 0.79, m.b * 0.5 + r.b * 0.44 + w * 0.20 - 0.10) * age;
	vec3 pc = paint * mix(0.68, 1.22, p.b) * mix(1.0, 0.6 + 0.6 * m.g, w * (0.35 + 0.65 * age));
	vec3 bare = mix(vec3(0.13, 0.115, 0.105), vec3(0.24, 0.10, 0.05), smoothstep(0.4, 0.7, r.b)) * mix(0.6, 1.4, r.b);
	c = mix(pc, bare, chip);
	rough = clamp(mix(mix(0.46, 0.66, w), 0.55, chip) + (p.a - 0.5) * 0.35 + (m.r - 0.5) * 0.4 - gloss, 0.13, 1.0);
	metal = chip * 0.5;
	vec2 n = (mix(p.rg, r.rg, chip) * 2.0 - 1.0) * bump;
	N = normalize(t0 * n.x + b0 * n.y + n0);
	float up = (inv_view * vec4(N, 0.0)).y;
	float d = smoothstep(0.55, 1.0, up) * smoothstep(0.42, 0.72, m.r * 0.6 + m.g * 0.4 + (p.b - 0.5) * 0.3) * age;
	c = mix(c, vec3(0.30, 0.135, 0.07) * mix(0.7, 1.2, m.b), d * 0.7); rough = mix(rough, 0.95, d); metal *= 1.0 - d;
}
void light() {
	vec3 h = normalize(LIGHT + VIEW); float nl = max(dot(NORMAL, LIGHT), 0.0), nh = max(dot(NORMAL, h), 0.0), vh = max(dot(VIEW, h), 0.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02), a2 = a * a, k = nh * nh * (a2 - 1.0) + 1.0;
	float s = a2 / (PI * k * k) * (0.04 + 0.96 * pow(1.0 - vh, 5.0)) * nl / (4.0 * max(vh * vh, 0.1) * (ROUGHNESS + 0.5)) * 3.0;
	bool lamp = SPECULAR_AMOUNT > 1.6;
	DIFFUSE_LIGHT += (lamp ? nl : (nl - max(dot(gn, LIGHT), 0.0)) * 0.9 * lit) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(s, 6.0) * ATTENUATION * LIGHT_COLOR / PI * (lamp ? 1.0 : lit);
}
