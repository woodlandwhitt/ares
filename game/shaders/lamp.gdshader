shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A lamp in dust: you see the glow long before you see the lamp.
uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.26);
uniform float reach = 34.0;
uniform float foot = 0.0; // how far the lamp is off the ground (0: nowhere near it). The glow is gone by the time it gets there, so nothing cuts it
varying float k;
varying float up;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); float s = length(MODEL_MATRIX[0].xyz); k = exp(-length(c.xyz) / reach); up = dot(vec2(INV_VIEW_MATRIX[0].y, INV_VIEW_MATRIX[1].y), VERTEX.xy * s); c.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * c;
}
void fragment() { float d = length(UV - 0.5) * 2.0, low = foot > 0.0 ? max(0.0, -up) / foot : 0.0; d = sqrt(d * d + low * low); ALBEDO = tint * (pow(max(0.0, 1.0 - d), 2.4) * 0.75 + smoothstep(0.09, 0.02, d) * 1.6) * k; ALPHA = 1.0; }
