// Painted steel inside a dead ship. The light was worked out beforehand and is stored; live lights only add shine and the
// bumps' own light and dark, except the helmet lamp, which lights things properly.
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
global uniform float fine;                         // the graphics setting: 0 low, 1 medium, 2 high
uniform float tile = 0.5;
uniform float gloss = 0.0;
uniform float bump = 1.0;
uniform float exposure = 5.0;
uniform vec2 power = vec2(0.0);
uniform float flicker = 1.0;
uniform vec3 high_bay = vec3(1.0, 0.80, 0.55);      // the colour of the switched lights
uniform float age = 1.0;                           // 1 = thirty years on Mars, 0 = left the factory this morning
varying vec3 gn; varying vec3 wp; varying float lit;
// The same picture, picked up and put down somewhere else every few metres, so nothing's ever next to a copy of itself.
vec4 shuffled(sampler2D tex, vec2 uv, float k, vec2 dx, vec2 dy) {
	k *= 8.0;
	float i = floor(k), f = smoothstep(0.25, 0.75, k - i);
	vec2 a = sin(vec2(3.0, 7.0) * i), b = sin(vec2(3.0, 7.0) * (i + 1.0));
	return mix(textureGrad(tex, uv + a, dx, dy), textureGrad(tex, uv + b, dx, dy), f);
}
void surface_(vec2 uv, vec3 paint, float w, vec3 n0, vec3 t0, vec3 b0, mat4 inv_view, float dist, out vec3 c, out float rough, out float metal, out vec3 N) {
	float near = smoothstep(3.0, 0.5, dist) * min(fine, 1.0);     // the grain of it, once you've got your nose to it
	vec2 qv = uv.yx * tile * 6.7 + 0.37, qx = dFdx(qv), qy = dFdy(qv);
	vec4 p = texture(detail, uv * tile), q = vec4(0.5), r;
	vec2 rv = uv * 0.31 + 0.2;
	vec3 m = texture(macro, uv * 0.085).rgb, m2 = texture(macro, uv.yx * 0.0231 + 0.61).rgb;
	if (fine > 0.5 && age > 0.05) r = shuffled(rust, rv, m2.r, dFdx(rv), dFdy(rv)); else r = texture(rust, rv);
	if (near > 0.004) q = textureGrad(detail, qv, qx, qy);         // not looked up unless it's going to be seen
	m = mix(m, m2.brg, 0.30);
	float chip = smoothstep(0.70, 0.79, m.b * 0.5 + r.b * 0.44 + w * 0.20 - 0.10 + (m2.g - 0.5) * 0.24) * age;
	vec3 pc = paint * mix(1.0, 0.80 + 0.40 * q.b, near) * mix(0.68, 1.22, p.b) * mix(1.0, 0.6 + 0.6 * m.g, w * (0.35 + 0.65 * age));
	vec3 bare = mix(vec3(0.13, 0.115, 0.105), vec3(0.24, 0.10, 0.05), smoothstep(0.4, 0.7, r.b)) * mix(0.6, 1.4, r.b);
	pc *= mix(1.0, 0.80 + 0.40 * m2.b, age);                       // some of it faded more than the rest
	c = mix(pc, bare, chip);
	rough = clamp(mix(mix(0.46, 0.66, w), 0.55, chip) + (p.a - 0.5) * 0.35 + (m.r - 0.5) * 0.4 - gloss, 0.13, 1.0);
	// Scraped paint exposes a thin lip of bare metal against older rust.
	float wear = 4.0*chip*(1.0-chip)*min(fine,1.0);
	c += vec3(0.11,0.085,0.055)*wear;
	metal = min(0.9,chip*0.50+wear*0.48);
	rough = max(0.17,rough-wear*0.22);
	rough = clamp(rough + (q.a - 0.5) * 0.28 * near, 0.13, 1.0);
	vec2 n = (mix(p.rg, r.rg, chip) * 2.0 - 1.0) * bump + (q.rg * 2.0 - 1.0) * bump * 0.45 * near;
	N = normalize(t0 * n.x + b0 * n.y + n0);
	float up = (inv_view * vec4(N, 0.0)).y;
	float d = smoothstep(0.55, 1.0, up) * smoothstep(0.46, 0.63, m.r * 0.6 + m.g * 0.4 + (p.b - 0.5) * 0.42 + (r.b - 0.5) * 0.30) * age;
	c = mix(c, vec3(0.30, 0.135, 0.07) * mix(0.7, 1.2, m.b), d * 0.7); rough = mix(rough, 0.95, d); metal *= 1.0 - d;
}
// What a shiny thing in this room would show you: the room's own light, broken up, and more of it the lower you look.
vec3 sheen(vec3 l, vec3 N, vec3 V, float rough, mat4 inv_view) {
	vec3 R = (inv_view * vec4(reflect(-V, N), 0.0)).xyz;
	float f = 0.035 + 0.42 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
	float s = (1.0 - rough); s *= s;
	float room = 0.65 + 0.6 * max(R.y, 0.0);
	if (fine > 0.5 && f * s > 0.003) room *= mix(0.72, 1.22, smoothstep(0.30, 0.75, textureLod(macro, R.xz * 0.35 + R.y * 0.2, 1.0).g));
	return l * f * s * room * 1.5;
}
void light() {
	vec3 h = normalize(LIGHT + VIEW); float nl = max(dot(NORMAL, LIGHT), 0.0), nh = max(dot(NORMAL, h), 0.0), vh = max(dot(VIEW, h), 0.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02), a2 = a * a, k = nh * nh * (a2 - 1.0) + 1.0;
	float s = a2 / (PI * k * k) * (0.04 + 0.96 * pow(1.0 - vh, 5.0)) * nl / (4.0 * max(vh * vh, 0.1) * (ROUGHNESS + 0.5)) * 3.0;
	bool lamp = SPECULAR_AMOUNT > 1.6;
	DIFFUSE_LIGHT += (lamp ? nl : (nl - max(dot(gn, LIGHT), 0.0)) * 0.9 * lit) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += min(s, 6.0) * ATTENUATION * LIGHT_COLOR / PI * (lamp ? 1.0 : lit);
}
