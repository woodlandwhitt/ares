shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform vec3 sun;
uniform float clock;
varying vec3 p;
varying vec3 outward;
void vertex(){
	p = NORMAL;
	outward = MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n = normalize(p);
	vec3 w = pow(abs(n),vec3(4.));
	w /= dot(w,vec3(1.));
	vec2 wind = clock*vec2(.0015,-.0006);
	float bulk = dot(w,vec3(texture(vapour,n.yz*.64+wind).r,texture(vapour,n.zx*.64+wind).r,texture(vapour,n.xy*.64+wind).r));
	float curl = texture(vapour,(n.xy+n.z*vec2(.48,.72))*2.4-wind*.8).r;
	float density = smoothstep(.06,.74,bulk*.86+curl*.44);
	float lit = dot(normalize(outward),normalize(sun));
	float day = smoothstep(-.23,.51,lit);
	vec3 shade = mix(vec3(.035,.07,.15),vec3(.81,.94,1.),day);
	shade += vec3(.62,.23,.06)*exp(-abs(lit)*6.);
	ALBEDO = shade*(.65+.46*curl+.15*density);
	ALPHA = density*.88*smoothstep(0.,38.,length(VERTEX))*(FRONT_FACING ? 1. : .74);
}
