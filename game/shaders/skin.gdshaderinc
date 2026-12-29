// Fur, cloth and gloves. The big picture's painted on each of them; what it's made of, hair by hair and thread by thread, is laid over it when you're near enough to see.
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
// Kept linear. Each channel is the coverage of an ink, including antialiasing.
uniform sampler2D livery : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dye : source_color = vec3(0.22, 0.36, 0.54);
uniform int textile = 0;
global uniform float fine;
uniform float tile = 8.0;
uniform float much = 1.0;
uniform float fuzz = 0.0;                          // how much the edges of it catch the light
uniform float occluded = 0.45;
void fragment() {
	vec3 c = texture(albedo, UV).rgb, o = texture(orm, UV).rgb, n = texture(nor, UV).xyz;
	float near = (1.0 - smoothstep(1.8, 5.5 + fine, length(VERTEX))) * min(fine, 1.0) * much * (1.0 - o.b);
	vec2 q = UV * tile, qx = dFdx(q), qy = dFdy(q);
	float rough = o.g;
#ifdef PRESS
	c = dress(c, o.b, rough);
#endif
	// The flight markings stay legible even on the low preset.
	if (textile == 1) {
		vec3 ink = texture(livery, UV).rgb;
		float cover = dot(ink, vec3(1.0));
		vec3 thread = vec3(0.012,0.024,0.042)*ink.r + dye*ink.g + vec3(0.96,0.90,0.73)*ink.b;
		float value = dot(c, vec3(0.3,0.55,0.15));
		float fabric = 1.0 - smoothstep(0.18,0.65,o.b);
		c = mix(c, c * max(0.0,1.0-cover) + thread * (0.71+0.29*value), fabric);
		rough = mix(rough, 0.65+ink.r*0.19, min(1.0,cover)*fabric);
	} else if (textile == 2) {
		// A faint chalk stripe in the dark wool. Fade it before it aliases.
		float yarn = UV.x*96.0;
		float line = smoothstep(0.36,0.50,abs(fract(yarn)-0.5)) * (1.0-smoothstep(0.08,0.43,fwidth(yarn)));
		float wool = (1.0-smoothstep(0.06,0.19,c.r)) * (1.0-o.b);
		c += wool * vec3(0.008,0.016,0.026) * (line + 0.26);
	} else if (textile == 3) {
		// Raised crosshatch in the rubber on the player's gloves.
		vec2 p = vec2(UV.x+UV.y,UV.y-UV.x)*64.0;
		vec2 width = fwidth(p);
		vec2 edge = abs(fract(p)-0.5);
		float pad = smoothstep(0.035,0.13,c.b)*(1.0-smoothstep(0.40,0.63,c.b))*(1.0-o.b);
		pad *= 1.0-smoothstep(0.18,0.52,max(width.x,width.y));
		float groove = smoothstep(0.31,0.48,max(edge.x,edge.y))*pad;
		c *= 1.0-0.25*groove;
		rough = mix(rough,0.59+0.29*groove,pad);
	}
	if (near > 0.01) {
		vec4 g = textureGrad(grain, q, qx, qy);
		// Weave follows the suit UVs. A second thread direction breaks up
		// broad monochrome highlights on cuffs and faces in close shots.
		if (fine > 1.5 && near > 0.24) {
			vec4 crossgrain = textureGrad(grain,q.yx*1.87+0.23,qx.yx*1.87,qy.yx*1.87);
			g.rg += (crossgrain.gr-0.5)*0.30*near;
			g.b += (crossgrain.b-0.5)*0.24*near;
		}
		c *= mix(1.0, 0.39 + 1.22 * g.b, near);
		n.xy = clamp(n.xy + (g.rg - 0.5) * 0.93 * near, 0.0, 1.0);
		rough = clamp(rough + (g.a - 0.5) * 0.45 * near, 0.05, 1.0);
	}
#ifdef MOUTH
	// where a mouth opens, what's between the teeth and the tongue isn't more tooth. It's the dark
	float pulled = min(length(dFdx(was)) / max(length(dFdx(is_)), 1e-7), length(dFdy(was)) / max(length(dFdy(is_)), 1e-7));
	float dark = 1.0 - smoothstep(0.28, 0.50, pulled), tooth = smoothstep(0.42, 0.55, min(c.g, c.b)) * smoothstep(0.20, 0.13, c.r - c.b), wet = smoothstep(0.10, 0.05, c.g);
	dark *= max(wet, tooth * smoothstep(0.24, 0.27, COLOR.r) * smoothstep(0.93, 0.90, COLOR.r)); c = mix(c, vec3(0.045, 0.006, 0.006), dark); rough = mix(rough, 0.9, dark);
#endif
	ALBEDO = c; NORMAL_MAP = n; ROUGHNESS = rough; METALLIC = o.b; AO = o.r; AO_LIGHT_AFFECT = occluded;
	RIM = fuzz * (1.0 + near * 0.32); RIM_TINT = 0.78;
#ifdef MOUTH
	// Lift the hair tips without flattening the sockets or the mouth.
	BACKLIGHT = c*fuzz*o.r*0.44;
#else
	// A narrow satin reflection along the pressure seams.
	CLEARCOAT = smoothstep(0.28,0.78,o.b) * 0.32 * near;
	CLEARCOAT_ROUGHNESS = 0.38;
#endif
}
