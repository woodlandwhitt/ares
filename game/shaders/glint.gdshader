shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Something shiny, if you're looking for it: a small star that comes and goes.
uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.72);
varying float on;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float t = TIME * 0.9 + fract(sin(dot(o.xz, vec2(12.9, 78.2))) * 437.5) * 6.28; on = pow(max(0.0, sin(t)), 6.0); vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0); float far = length(c.xyz); on *= smoothstep(70.0, 45.0, far); float s = length(MODEL_MATRIX[0].xyz) * (0.55 + far * 0.028); c.xy += VERTEX.xy * s; POSITION = PROJECTION_MATRIX * c; }
void fragment() { vec2 p = abs(UV - 0.5) * 2.0; float d = length(p); float k = pow(max(0.0, 1.0 - d), 3.0) * 0.6 + pow(max(0.0, 1.0 - d), 1.5) * (0.004 / (p.x + 0.006) + 0.004 / (p.y + 0.006)) * 0.55; ALBEDO = tint * k * on; ALPHA = 1.0; }
