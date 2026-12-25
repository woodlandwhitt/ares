// Fur, cloth and gloves. The big picture's painted on each of them; what it's made of, hair by hair and thread by thread, is laid over it when you're near enough to see.
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float fine;
uniform float tile = 8.0;
uniform float much = 1.0;
uniform float fuzz = 0.0;                          // how much the edges of it catch the light
uniform float occluded = 0.45;
void fragment() {
	vec3 c = texture(albedo, UV).rgb, o = texture(orm, UV).rgb, n = texture(nor, UV).xyz;
	float near = smoothstep(4.5, 1.0, length(VERTEX)) * min(fine, 1.0) * much * (1.0 - o.b);
	vec2 q = UV * tile, qx = dFdx(q), qy = dFdy(q);
	float rough = o.g;
	if (near > 0.01) {
		vec4 g = textureGrad(grain, q, qx, qy);
		c *= mix(1.0, 0.58 + 0.84 * g.b, near);
		n.xy = clamp(n.xy + (g.rg - 0.5) * 0.75 * near, 0.0, 1.0);
		rough = clamp(rough + (g.a - 0.5) * 0.35 * near, 0.05, 1.0);
	}
	ALBEDO = c; NORMAL_MAP = n; ROUGHNESS = rough; METALLIC = o.b; AO = o.r; AO_LIGHT_AFFECT = occluded;
	RIM = fuzz; RIM_TINT = 0.6;
}
