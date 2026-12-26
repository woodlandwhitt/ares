shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Steam and dust, rolling out from under it, lit from inside.
uniform sampler2D puff : filter_linear_mipmap, repeat_enable;
uniform float age = 0.0;
uniform float fire = 0.0;
uniform float seed = 0.0;
uniform float way = 0.0;                         // which side of it the fire's on
void fragment() { vec2 u = UV * 2.0 - 1.0; float n = texture(puff, UV * 0.62 + vec2(seed, seed * 0.7 + age * 0.006)).r * 0.6 + texture(puff, UV * 1.5 + vec2(seed * 1.3, -age * 0.010)).g * 0.4; float d = length(u * vec2(1.0, 1.12)); float a = smoothstep(1.0, 0.45, d + (0.5 - n) * 0.95) * smoothstep(-0.98, -0.72, -u.y);
	float hot = clamp(1.05 - length(u - vec2(-way * 0.85, 0.35)) * 0.72, 0.0, 1.0); vec3 c = vec3(0.075, 0.082, 0.120) * (0.5 + n) * (1.0 - 0.3 * u.y) + vec3(1.0, 0.47, 0.17) * hot * hot * fire * (0.35 + 1.0 * n) * 2.2 + vec3(1.0, 0.42, 0.15) * fire * (0.15 + n) * 0.42 * clamp(1.25 - d, 0.0, 1.0); ALBEDO = c; ALPHA = a * smoothstep(0.0, 1.2, age) * 0.94 * exp(-max(age - 16.0, 0.0) * 0.03); }
