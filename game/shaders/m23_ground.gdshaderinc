render_mode diffuse_burley, specular_schlick_ggx;
// Martian ground: fine dust, coarse grit and layered rock, chosen by what the terrain tool painted into the vertices.
// red = bare rock, green = grit, blue = how much sky it sees, alpha = scorched
uniform sampler2D dust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripple : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D strata : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec3 pale : source_color = vec3(0.78, 0.54, 0.38);
uniform vec3 red : source_color = vec3(0.66, 0.40, 0.27);
uniform vec3 dark : source_color = vec3(0.33, 0.215, 0.165);
#include "res://shaders/m23_dial.gdshaderinc"
global uniform float fine;                         // the graphics setting: 0 low, 1 medium, 2 high
varying vec3 wp; varying vec3 wn; varying vec4 vc;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; vc = COLOR; }
void fragment() {
#ifdef ONLY
	if (dial_at(wp).z < 0.5) { discard; }
#endif
	float dist = length(VERTEX);
	float near = smoothstep(42.0, 6.0, dist), far = smoothstep(40.0, 170.0, dist);
	vec3 m1 = texture(macro, wp.xz * 0.0043, far * 4.5).rgb, m2 = texture(macro, wp.zx * 0.031 + 0.37, far * 2.0).rgb;
	m2 = mix(m2, vec3(0.5) + (m1.gbr - 0.5) * 0.35 + (m2 - 0.5) * 0.18, far);          // from a long way up, patches run together
	// fine dust and grit are smaller than a pixel from a long way off, so past there nobody looks them up
	vec2 px = dFdx(wp.xz), py = dFdy(wp.xz), dv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wp.xz * 0.43;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec4 a = texture(ripple, wp.xz * 0.115), g = vec4(0.5, 0.5, 0.45, 0.9);
	float reach = 34.0 + 46.0 * fine;
	if (dist < reach) {
		float go = smoothstep(reach, reach * 0.6, dist);
		a = mix(a, textureGrad(dust, dv, turn * px * 0.43, turn * py * 0.43), (0.35 + 0.3 * near) * go);
		g = mix(g, textureGrad(gravel, wp.xz * 0.36, px * 0.36, py * 0.36), go);
	}
	float grit = smoothstep(0.35 - 0.2 * far, 0.65 + 0.2 * far, mix(vc.g, 0.42, far * 0.8) + (g.b - 0.5) * 0.9 + (m2.g - 0.5) * 0.7);
	vec2 n = mix(a.rg, g.rg, grit) * 2.0 - 1.0;
	n *= mix(0.55, 1.15, near);
	vec3 col = mix(red, pale, smoothstep(0.25, 0.8, m1.r * 0.65 + m2.r * 0.35 + (m2.b - 0.5) * 0.25));
	col *= mix(1.0, mix(0.62, 1.38, a.b), 0.7 + 0.3 * near);
	vec3 gc = mix(dark, red, smoothstep(0.3, 0.75, g.b)) * mix(0.6, 1.5, g.b);
	col = mix(col, gc, grit * 0.72);
	// Sunlit gravel has polished facets. Fine dust fills the hollows and
	// softens their normals. Use the packed grain height at the current mip.
	float facets = smoothstep(0.38,0.78,g.b)*grit*near*min(fine,1.0);
	float rough = mix(0.96,0.84,grit)-facets*0.18;
	col *= mix(vec3(1.0),vec3(1.12,1.14,1.16),facets);
	col *= 1.0 - 0.14*grit*near*(1.0-smoothstep(0.26,0.47,g.b));
	n *= 0.91+0.23*facets;
	vec3 N = normalize(wn + vec3(n.x, 0.0, -n.y) * 0.9);
	vec2 level_grad = vec2(dFdx(wp.y),dFdy(wp.y));
	if (vc.r > 0.02) {
		// rock in its layers, seen from the side it faces
		vec2 uv = abs(wn.x) > abs(wn.z) ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y);
		vec2 rx = abs(wn.x) > abs(wn.z) ? vec2(px.y,-level_grad.x) : vec2(px.x,-level_grad.x);
		vec2 ry = abs(wn.x) > abs(wn.z) ? vec2(py.y,-level_grad.y) : vec2(py.x,-level_grad.y);
		vec4 r = textureGrad(strata, uv * 0.085, rx * 0.085, ry * 0.085), r2 = vec4(0.5);
		if (fine > 0.5 && dist < 160.0) r2 = textureGrad(strata, uv * 0.31 + 0.3, rx * 0.31, ry * 0.31);
		float band = textureLod(macro, vec2(wp.y * 0.021 + m2.b * 0.02, 0.2), 1.0).b;
		vec3 rc = mix(dark * 1.35, mix(red * 1.05, pale * 0.86, smoothstep(0.35, 0.7, band)), 0.35 + 0.65 * r.b) * mix(0.7, 1.35, r2.b);
		vec2 rn = (r.rg * 2.0 - 1.0) * 1.1 + (r2.rg * 2.0 - 1.0) * 0.6 * near;
		vec3 t = abs(wn.x) > abs(wn.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 RN = normalize(wn + t * rn.x + vec3(0.0, 1.0, 0.0) * rn.y);
		float k = smoothstep(0.25, 0.75, vc.r + (r.b - 0.5) * 0.6 - smoothstep(0.75, 0.95, wn.y) * 0.3);
		col = mix(col, rc, k); N = normalize(mix(N, RN, k)); rough = mix(rough, 0.88, k);
	}
	col = mix(col, col * vec3(0.26, 0.24, 0.25), vc.a * 0.85);
#ifndef ONLY
	vec3 on_ = dial_at(wp);
	if (on_.z < 0.997) {
		float tuft = gn(wp.xz * 7.0) * 0.5 + gn(wp.xz * 1.1) * 0.5;
		vec3 meadow = mix(vec3(0.15, 0.21, 0.07), vec3(0.32, 0.31, 0.12), smoothstep(0.35, 0.7, gn(wp.xz * 0.06))) * (0.55 + 0.85 * tuft);
		vec3 cinder = mix(vec3(0.13, 0.122, 0.1), vec3(0.24, 0.225, 0.18), smoothstep(0.35, 0.68, gfbm(wp.xz * 0.05, 4))) * (0.65 + 0.7 * tuft);
		cinder *= 1.0 - 0.6 * gn_line(wp.xz * 0.3, 0.03);
		col = col * on_.z + meadow * on_.x + cinder * on_.y;
		N = normalize(mix(normalize(wn + vec3(tuft - 0.5, 0.0, gn(wp.zx * 7.0) - 0.5) * 0.5), N, on_.z));
	}
#endif
	EMISSION = dial_static(wp);
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ROUGHNESS = rough; SPECULAR = 0.25;
	AO = vc.b; AO_LIGHT_AFFECT = 0.35;
}
