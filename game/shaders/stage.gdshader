shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Built sets: town, ducts, hotel. Everything is a stretched box, tube or ball, so the wear is worked out from its real size:
// rounded edges that catch the light, paint rubbed off corners, panel joints on anything big, dust where the floor meets it.
uniform vec3 color : source_color = vec3(0.3);
uniform float rough = 0.7;
uniform float metal = 0.0;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.55;                                // times the detail repeats, a metre
uniform float shape = 0.0;                                // 0 box, 1 anything round
uniform float joint = 1.0;                                // panel joints on big faces
uniform float wear = 1.0;
uniform float bump = 1.0;
uniform vec3 dust : source_color = vec3(0.42, 0.25, 0.17);
uniform float dusty = 1.0;
global uniform float fine;                                // the graphics setting: 0 low, 1 medium, 2 high
varying vec3 lp; varying vec3 ln; varying vec3 wp;
varying flat vec3 ext; varying flat vec3 ax; varying flat vec3 ay; varying flat vec3 az;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * s;
	ln = NORMAL;
	ext = s * 0.5;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 v = mat3(VIEW_MATRIX);
	ax = v * (MODEL_MATRIX[0].xyz / max(s.x, 1e-5)); ay = v * (MODEL_MATRIX[1].xyz / max(s.y, 1e-5)); az = v * (MODEL_MATRIX[2].xyz / max(s.z, 1e-5));
}
void fragment() {
	vec3 a = abs(ln);
	vec2 q; vec2 e; vec3 tu; vec3 tv;                     // where on this face, how big it is, and which way it runs
	float up = 0.0;
	if (a.y > a.x && a.y > a.z) { q = lp.xz; e = ext.xz; tu = ax; tv = az; up = 1.0; }
	else if (a.x > a.z) { q = lp.zy; e = ext.zy; tu = az; tv = ay; }
	else { q = lp.xy; e = ext.xy; tu = ax; tv = ay; }
	vec2 h = fract(vec2(MODEL_MATRIX[3].x * 0.137 + MODEL_MATRIX[3].z * 0.071, MODEL_MATRIX[3].z * 0.113 + MODEL_MATRIX[3].y * 0.19));
	vec4 d = texture(detail, q * tile + h);
	vec3 m = texture(macro, wp.xz * 0.041 + wp.y * 0.057 + h * 0.3).rgb;
	vec3 N = NORMAL;
	vec3 n = tu * (d.r * 2.0 - 1.0) + tv * (d.g * 2.0 - 1.0);
	N = normalize(N + n * 0.85 * bump);
	float grain = mix(0.80, 1.20, d.b);
	vec3 c = color * grain * mix(0.86, 1.10, m.g);
	float r = rough + (d.a - 0.6) * 0.30 + (m.r - 0.5) * 0.14;
	float me = metal;
	if (shape < 0.5) {
		vec2 g = e - abs(q);                               // how far in from the edges
		vec2 px = fwidth(q) + 1e-5;
		float big = min(e.x, e.y);
		// joints: a wide face is made of panels
		vec2 cell = vec2(2.0, up > 0.5 ? 2.0 : 1.35);
		vec2 many = step(cell * 0.80, e);
		if (joint > 0.0 && many.x + many.y > 0.5) {
			vec2 u = q / cell + 0.5;
			vec2 id = floor(u) * many;
			vec2 f = (abs(fract(u) - 0.5) - 0.5) * cell;      // 0 on a joint, minus further in
			float w = 0.011;
			vec2 line = many * (1.0 - smoothstep(vec2(w), vec2(w) + max(px, vec2(0.004)), -f)) * clamp(w * 2.6 / px, 0.0, 1.0);
			float l = max(line.x, line.y);
			float t = fract(sin(dot(id + floor(h * 40.0), vec2(12.99, 78.23))) * 4375.5);
			c *= mix(1.0, 0.88 + 0.22 * t, 0.8);
			r += (t - 0.5) * 0.13;
			c *= 1.0 - 0.62 * l * joint; r = mix(r, 0.95, l);
			vec2 lip = many * smoothstep(vec2(0.05), vec2(0.0), -f) * -sign(fract(u) - 0.5);      // the panel rolls over into the gap
			N = normalize(N + (tu * lip.x + tv * lip.y) * 0.30 * clamp(0.05 / max(px.x, px.y) - 0.6, 0.0, 1.0) * joint);
		}
		// corners: rounded, and rubbed bare
		float b = clamp(big * 0.32, 0.004, 0.032);
		vec2 k = clamp(1.0 - g / b, 0.0, 1.0);
		float near = clamp(b * 1.3 / max(px.x, px.y), 0.0, 1.0);
		N = normalize(N + (tu * sign(q.x) * k.x * k.x + tv * sign(q.y) * k.y * k.y) * 0.95 * near);
		float rub = smoothstep(0.0, 1.0, max(1.0 - g.x / (b * 1.5), 1.0 - g.y / (b * 1.5)) + (d.b - 0.5) * 1.6 + (m.b - 0.72) * 1.5 - 0.12) * near * wear;
		c = mix(c, color * 1.55 + 0.055, rub * 0.62); r = mix(r, 0.42, rub * 0.7); me = mix(me, 0.55, rub * 0.5);
		// it's darker where two things meet
		AO = mix(1.0, 0.72, max(k.x, k.y) * (1.0 - near));
	}
	// scuffs and what's drifted in
	float low = (1.0 - up) * smoothstep(0.55, 0.0, wp.y - 0.02 + (m.b - 0.7) * 0.5) * step(-0.4, wp.y);
	float flat_ = up * step(0.0, ln.y) * smoothstep(0.55, 0.85, m.g * 0.7 + d.b * 0.4);
	float g2 = clamp(low * 0.55 + flat_ * 0.42, 0.0, 0.8) * dusty;
	c = mix(c, dust * mix(0.55, 1.0, m.r), g2 * 0.6); r = mix(r, 0.94, g2); me *= 1.0 - g2;
	c *= mix(1.0, 0.80, (1.0 - up) * smoothstep(0.35, 0.0, wp.y) * dusty);
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.16, 1.0);
	METALLIC = clamp(me, 0.0, 1.0);
	SPECULAR = 0.5;
	NORMAL = N;
}
