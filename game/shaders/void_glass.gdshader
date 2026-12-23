shader_type spatial;
render_mode diffuse_burley;
// The visor of an empty suit. Black, until it's listening.
uniform vec3 listening : source_color = vec3(0.788, 0.722, 1.0);
uniform float glow = 0.0;
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.012, 0.011, 0.013); ROUGHNESS = 0.12; METALLIC = 0.0; SPECULAR = 0.8;
	float w = sin(op.x * 46.0 + TIME * 31.0) * sin(op.x * 17.0 - TIME * 19.0) * 0.07 * glow * smoothstep(0.75, 0.1, abs(op.x));
	float line = smoothstep(0.030, 0.004, abs(op.y - 0.05 - w)) * smoothstep(0.80, 0.55, abs(op.x));
	float halo = smoothstep(0.42, 0.0, abs(op.y - 0.05)) * smoothstep(0.9, 0.2, abs(op.x));
	EMISSION = listening * (line * 5.0 + halo * 0.35) * glow + vec3(0.02, 0.024, 0.03) * fr;
}
