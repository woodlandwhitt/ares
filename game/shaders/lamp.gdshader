shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A lamp in dust: you see the glow long before you see the lamp.
uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.26);
uniform float reach = 34.0;
varying float k;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); float s = length(MODEL_MATRIX[0].xyz); k = exp(-length(c.xyz) / reach); c.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * c;
}
void fragment() { float d = length(UV - 0.5) * 2.0; ALBEDO = tint * (pow(max(0.0, 1.0 - d), 2.4) * 0.75 + smoothstep(0.09, 0.02, d) * 1.6) * k; ALPHA = 1.0; }
