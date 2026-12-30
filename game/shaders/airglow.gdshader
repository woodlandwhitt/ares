shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 sun;
varying vec3 world_normal;
void vertex() {
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 n=normalize(world_normal);
	vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float edge=clamp(-dot(n,eye),0.,1.);
	float light=smoothstep(-.52,.29,dot(normalize(n+eye*edge),normalize(sun)));
	vec3 air=mix(vec3(.043,.18,.69), vec3(.21,.78,1.26), smoothstep(.16,.32,edge));
	ALBEDO=air*(.14+light)*pow(smoothstep(0.,.34,edge),2.3);
}
