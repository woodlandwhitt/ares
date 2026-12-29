shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
// A bubble: clear in the middle, bright at the rim, with a window of sky across the top.
uniform vec3 tint : source_color = vec3(0.75, 0.86, 0.9);
uniform float dust = 0.28;
global uniform float fine;
uniform vec4 companion = vec4(0.0); // animated shell in world space, xyz center and w radius
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float d = smoothstep(0.55, 0.9, n(UV * vec2(18.0, 9.0)) * 0.6 + n(UV * vec2(60.0, 30.0)) * 0.4) * dust * smoothstep(0.35, 0.75, UV.y);
	// Trace the reflected view ray against the other actor's actual helmet.
	// Keep the centre clear enough to read a face under the glass.
	vec3 ray = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.)).xyz);
	float bounce = 0.;
	if (fine > 0.5 && companion.w > 0. && length(VERTEX) < 8.0) {
		vec3 offset = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz - companion.xyz;
		float b = dot(offset,ray);
		float disc = b*b - dot(offset,offset) + companion.w*companion.w;
		if (disc > 0. && b < 0.) {
			float t = -b - sqrt(disc);
			if (t > 0.001) {
				vec3 hit = normalize(offset + t*ray);
				bounce = 0.11 + 0.69*pow(1.0-max(0.,dot(hit,-ray)),2.) + 0.33*max(0.,hit.y);
			}
		}
	}
	float edge = smoothstep(0.06,0.65,fr)*(1.-d);
	// Two fine bands along the upper edge of the laminated visor.
	// Fade them before they can obscure a face, even seen from below.
	float rim = smoothstep(0.03,0.22,fr)*(1.0-smoothstep(0.42,0.74,fr));
	float line = abs(ray.y-0.52);
	float bevel = (1.0-smoothstep(0.018,0.087,line)) + 0.42*(1.0-smoothstep(0.005,0.033,abs(line-0.126)));
	float glint = rim*bevel*(1.0-d)*smoothstep(0.0,0.22,NORMAL.y);
	EMISSION = vec3(0.67,0.84,1.0)*glint*0.48 + vec3(0.31,0.58,0.67)*edge*0.24 + vec3(0.86,0.69,0.50)*bounce;
	ALBEDO = mix(tint, vec3(0.62, 0.36, 0.2), d);
	ROUGHNESS = mix(0.03, 0.8, d);
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = clamp(0.027 + fr * 0.49 + d * 0.29 + bounce * 0.46 + glint * 0.18, 0.0, 1.0);
}
