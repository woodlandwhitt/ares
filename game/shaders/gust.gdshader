shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sand going past sideways. Each streak lives in a box round the camera and comes back in the other side.
uniform vec3 wind = vec3(0.7, -0.05, 0.6);
uniform float amount = 0.0;
varying float k;
float h(float n) { return fract(sin(n * 91.7) * 43758.5); }
void vertex() {
	float i = float(INSTANCE_ID); vec3 box = vec3(15.0, 6.0, 15.0), c = CAMERA_POSITION_WORLD, w = normalize(wind); float sp = 9.0 + h(i + 3.0) * 11.0;
	vec3 p = vec3(h(i), h(i + 11.0), h(i + 23.0)) * box + w * sp * TIME; p.y += sin(TIME * 2.0 + i) * 0.2; p = mod(p - c + box * 0.5, box) - box * 0.5 + c;
	vec3 to = normalize(p - c), side = normalize(cross(w, to)); float l = 0.10 + sp * 0.022; vec3 v = p + w * VERTEX.x * l + side * VERTEX.y * 0.006 * (0.6 + h(i + 5.0));
	k = smoothstep(0.5, 1.6, distance(p, c)) * smoothstep(7.5, 4.5, distance(p, c)) * (0.4 + 0.6 * h(i + 7.0));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(v, 1.0);
}
void fragment() { ALBEDO = vec3(0.50, 0.34, 0.24); ALPHA = amount * k * 0.55 * (1.0 - abs(UV.x - 0.5) * 2.0); }
