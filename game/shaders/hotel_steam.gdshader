shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// The channels are independent noise fields. Drift them at different speeds.
uniform sampler2D puff : filter_linear_mipmap, repeat_enable;
varying float seed;

void vertex() {
	seed = float(INSTANCE_ID)*0.331;
}

void fragment() {
	vec2 p = UV + vec2(seed, TIME*0.49 + seed*1.81);
	float n = 0.65*texture(puff, p*vec2(0.53, 1.04)).r
	        + 0.35*texture(puff, 1.63*p + vec2(0.0, TIME*0.18)).g;
	float height = 1.0-UV.y;
	float edge = abs(2.0*UV.x-1.0);
	float plume = (1.0-smoothstep(0.16, 1.0, edge+(0.48-n)*0.42))
	              * (1.0-smoothstep(0.29, 1.0, height + (0.46-n)*0.47));
	ALBEDO = mix(vec3(1.0, 0.27, 0.10), vec3(0.79, 0.68, 0.56), smoothstep(0.0, 0.49, height)) * (0.36+n);
	ALPHA = plume * clamp(0.07 + n*0.60, 0.1, 0.72);
}
