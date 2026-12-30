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
	// Blend two scales of bathymetry to break up the repeating coastline.
	float shelf=texture(coast,vec2(.13-UV.x,UV.y)).r;
	float level=mix(texture(coast,UV*vec2(2.,1.)).r,shelf,.19);
	float land=smoothstep(.557,.584,level);
	float reef=exp(-abs(level-.549)*65.);
	float clouds=texture(cloud,UV+vec2(time_*.0009,0.)).r;
	vec3 ocean=mix(vec3(.003,.023,.127),vec3(.012,.37,.49),smoothstep(.34,.56,level));
	vec3 terrain=mix(ocean,vec3(.27,.208,.109)*level*1.42,land);
	float spec=pow(max(0.,dot(reflect(-l,NORMAL),VIEW)),83.);
	float rim=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
	vec3 surface=mix(terrain+reef*vec3(.027,.19,.23)+spec*(1.-land),vec3(.91,.99,1.),smoothstep(.12,.84,clouds)*.85);
	float lights=step(.74,fract(sin(dot(floor(UV*vec2(992.,480.)),vec2(55.71,37.44)))*42721.));
	ALBEDO=surface*(.042+1.32*smoothstep(-.09,.81,lit))+rim*vec3(.13,.44,.73)+vec3(1.9,.62,.13)*lights*reef*(pulse+.035);
}
