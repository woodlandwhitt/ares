shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, depth_prepass_alpha;
uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_disable;
uniform float gale = 0.0;
varying float k;
void vertex() { vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; k = fract(sin(dot(o, vec3(12.9, 78.2, 37.7))) * 43758.5); float t = TIME * (1.1 + k) + k * 40.0; VERTEX.xy += vec2(sin(t), cos(t * 1.2)) * 0.018 * (VERTEX.y + 0.5) + vec2(sin(TIME * 17.0 + k * 30.0), cos(TIME * 21.0 + k * 9.0)) * 0.040 * gale * (VERTEX.y + 0.5); NORMAL = normalize(NORMAL * 0.4 + vec3(0.0, 0.6, 0.0) + normalize(o - vec3(-6.0, 4.2, -3.2)) * 0.7); }
void fragment() { vec4 c = texture(leaf, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; vec3 g = c.rgb * mix(vec3(0.62, 0.72, 0.42), vec3(1.0, 1.0, 0.62), k); ALBEDO = g; ROUGHNESS = 0.9; BACKLIGHT = g * vec3(1.2, 1.3, 0.5) * 0.8; }
