shader_type canvas_item;
// An old broadcast: a square picture, a curved tube, lines, a little ghosting.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount = 1.0;          // 0 lets go of the frame
uniform float roll = 0.0;            // the picture slips
uniform float aspect = 2.2;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; p.x *= aspect; vec2 q = p / vec2(1.3333, 1.0);       // -1 to 1 across the tube
	float r = dot(q, q); vec2 b = q * (1.0 + r * 0.022);
	float inside = smoothstep(1.0, 0.985, abs(b.x)) * smoothstep(1.0, 0.985, abs(b.y));
	vec2 u = vec2(b.x * 1.3333 / aspect, b.y) * 0.5 + 0.5; u.y = fract(u.y + roll);
	float line = floor(UV.y * 480.0); u.x += (hash(vec2(line, floor(TIME * 30.0))) - 0.5) * 0.0011 + sin(u.y * 9.0 + TIME * 2.0) * 0.0005;
	vec3 c = textureLod(screen, u, 0.8).rgb; vec3 g = textureLod(screen, u - vec2(0.006, 0.0), 1.6).rgb; c = mix(c, g, 0.22);
	c.r = mix(c.r, textureLod(screen, u + vec2(0.0018, 0.0), 1.2).r, 0.8); c.b = mix(c.b, textureLod(screen, u - vec2(0.0018, 0.0), 1.2).b, 0.8);
	float l = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(l), c, 0.62) * vec3(1.05, 1.0, 0.90); c = c * 0.93 + 0.035;
	c *= 0.86 + 0.14 * sin(UV.y * 480.0 * 3.14159); c += (hash(UV * vec2(640.0, 480.0) + fract(TIME) * 91.0) - 0.5) * 0.06;
	c *= 1.0 - r * 0.20; c += vec3(0.05) * smoothstep(0.06, 0.0, abs(fract(UV.y * 0.7 - TIME * 0.11) - 0.5) - 0.02) * 0.5;
	COLOR = vec4(mix(vec3(0.0), c, inside), amount);
}
