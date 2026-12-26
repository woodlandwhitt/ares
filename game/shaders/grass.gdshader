shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// A lawn, from about ankle height. It leans away from you, and when the noise gets here it lies down.
uniform vec3 cub = vec3(0.0, -99.0, 0.0);
uniform float wave = -99.0;                     // how far across the lawn the noise has got
uniform float gale = 0.0;                       // and how hard it's still blowing
varying float up; varying float shade; varying vec3 tint;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = UV.y; float b = up * up; float r = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 43758.5);
	float t = TIME * 1.3 + r * 6.0 + o.x * 0.7; vec2 lean = vec2(sin(t), cos(t * 0.8)) * 0.010 + vec2(0.012 * sin(TIME * 0.5 + o.x * 0.4 + o.z * 0.3), 0.0);
	float q = (o.z - wave) / 1.5, hit = exp(-q * q); lean += vec2(sin(TIME * 19.0 + r * 30.0) * 0.012, 0.035 + 0.018 * sin(TIME * 23.0 + r * 9.0)) * gale * step(wave, 60.0) * (1.0 - smoothstep(wave - 1.0, wave + 0.5, o.z)) + vec2(0.0, 0.085) * hit;
	vec2 away = p.xz - cub.xz; float d = length(away); lean += away / max(d, 0.02) * smoothstep(0.30, 0.06, d) * 0.085; 
	p.xz += lean * b; p.y -= dot(lean, lean) * b * 5.0 + smoothstep(0.26, 0.04, d) * 0.045 * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.72)); shade = 0.55 + 0.45 * fract(r * 17.3); tint = mix(vec3(0.150, 0.270, 0.070), vec3(0.310, 0.370, 0.120), fract(r * 41.7));
}
void fragment() {
	vec3 c = tint * shade * mix(0.30, 1.25, up); ALBEDO = c; ROUGHNESS = 0.55; SPECULAR = 0.35; BACKLIGHT = c * vec3(1.1, 1.25, 0.5) * 0.9 * up; AO = mix(0.55, 1.0, up); AO_LIGHT_AFFECT = 0.5;
	NORMAL = FRONT_FACING ? NORMAL : NORMAL;
}
