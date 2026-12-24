shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The ones worth steering by. They face you, and they don't twinkle much: there's hardly any air.
uniform float amount = 1.0;
varying vec4 c;
void vertex() {
	c = INSTANCE_CUSTOM; c.a = COLOR.a; vec3 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float s = length(MODEL_MATRIX[0].xyz); v.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0; float core = smoothstep(0.16, 0.05, d), glow = pow(max(0.0, 1.0 - d), 3.0) * 0.34;
	ALBEDO = c.rgb * (core * 1.6 + glow) * amount * (0.94 + 0.06 * sin(TIME * 3.0 + c.a * 40.0)); ALPHA = 1.0;
}
