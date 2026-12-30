shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D coast : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D cloud : filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform float time_;
uniform float pulse;
void fragment() {
	vec3 l=normalize((VIEW_MATRIX*vec4(sun,0.)).xyz);
	float lit=dot(NORMAL,l);
	float level=texture(coast,UV*vec2(2.,1.)).r;
	float land=smoothstep(.327,.36,level);
	float reef=exp(-abs(level-.319)*39.);
	float clouds=texture(cloud,UV+vec2(time_*.0009,0.)).r;
	vec3 ocean=mix(vec3(.005,.06,.16),vec3(.014,.48,.55),smoothstep(.05,.33,level));
	vec3 terrain=mix(ocean,vec3(.37,.245,.17)*level*1.89,land);
	float spec=pow(max(0.,dot(reflect(-l,NORMAL),VIEW)),83.);
	float rim=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	vec3 surface=mix(terrain+reef*.18+spec*(1.-land),vec3(.91,.99,1.),smoothstep(.19,.88,clouds)*.89);
	float lights=step(.74,fract(sin(dot(floor(UV*vec2(992.,480.)),vec2(55.71,37.44)))*42721.));
	ALBEDO=surface*(.042+1.32*smoothstep(-.09,.81,lit))+rim*vec3(.13,.44,.73)+vec3(1.9,.62,.13)*lights*reef*(pulse+.035);
}
