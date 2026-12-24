shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The top of the storm, seen by the only one tall enough to be above it.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec3 sun = vec3(-0.6, 0.05, -0.79);
uniform float amount = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = textureLod(macro, wp.xz * 0.011 + vec2(TIME * 0.012, TIME * 0.007), 0.0).r, b = textureLod(macro, wp.xz * 0.043 - vec2(TIME * 0.02, 0.0), 0.0).g;
	VERTEX.y += (a - 0.5) * 2.6 + (b - 0.5) * 0.9; wp.y += (a - 0.5) * 2.6;
}
void fragment() {
	vec2 q = wp.xz * 0.011 + vec2(TIME * 0.012, TIME * 0.007), r = wp.xz * 0.043 - vec2(TIME * 0.02, 0.0);
	float a = texture(macro, q).r, b = texture(macro, r).g, c = texture(macro, wp.xz * 0.12 + vec2(TIME * 0.05, 0.0)).b;
	float d = (texture(macro, q + sun.xz * 0.010).r - a) * 5.0 + (texture(macro, r + sun.xz * 0.012).g - b) * 2.4;
	vec3 e = normalize(wp - CAMERA_POSITION_WORLD); float toward = pow(max(dot(normalize(vec3(e.x, 0.0, e.z)), normalize(vec3(sun.x, 0.0, sun.z))), 0.0), 3.0), far = smoothstep(10.0, 150.0, distance(wp, CAMERA_POSITION_WORLD));
	vec3 col = mix(vec3(0.105, 0.066, 0.052), vec3(0.20, 0.135, 0.105), a * 0.6 + b * 0.3 + c * 0.1);
	col += vec3(0.10, 0.17, 0.24) * toward * (0.35 + far) + vec3(0.12, 0.13, 0.15) * clamp(-d, -0.4, 1.0) * (0.4 + toward);
	ALBEDO = mix(col, mix(vec3(0.13, 0.085, 0.07), vec3(0.24, 0.32, 0.40), toward), far * 0.7);
	ALPHA = amount * clamp(0.80 + (a - 0.5) * 0.9 + far, 0.0, 1.0);
}
