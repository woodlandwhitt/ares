shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The air round a planet, seen edge-on.
uniform vec3 air : source_color = vec3(0.35, 0.6, 1.0);
uniform vec3 sun = vec3(-0.6, 0.45, -0.6);
varying vec3 wn;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float f = max(-dot(normalize(wn), v), 0.0);
	ALBEDO = air * pow(smoothstep(0.0, 0.42, f), 3.2) * smoothstep(-0.35, 0.45, dot(normalize(wn), normalize(sun))) * 0.9;
}
