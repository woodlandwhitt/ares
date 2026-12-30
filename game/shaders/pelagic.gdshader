shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D coast : filter_linear_mipmap,repeat_enable;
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
	float land=smoothstep(.827,.855,level);
	float reef=exp(-abs(level-.822)*65.);
	vec2 air=UV+vec2(time_*.0012,0.);
	float clouds=texture(cloud,air).r*.83+texture(cloud,air*3.4-vec2(time_*.002,0.)).r*.34;
	float shadow=texture(cloud,air+vec2(.004,.003)).r;
	vec3 ocean=mix(vec3(.005,.051,.205),vec3(.012,.36,.43),smoothstep(.555,.822,level));
	vec3 terrain=mix(ocean,vec3(.145,.194,.117)*level,land);
	float spec=pow(max(0.,dot(reflect(-l,NORMAL),VIEW)),83.);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.22);
	vec3 surface=mix(terrain*(1.-.59*shadow)+reef*vec3(.027,.19,.23)+spec*(1.-land),vec3(.91,.99,1.),smoothstep(.04,.72,clouds)*.94);
	float lights=step(.74,fract(sin(dot(floor(UV*vec2(992.,480.)),vec2(55.71,37.44)))*42721.));
	ALBEDO=surface*(.042+1.32*smoothstep(-.09,.81,lit))+rim*mix(vec3(.021,.054,.245),vec3(.24,.76,1.29),smoothstep(-.48,.2,lit))+vec3(1.9,.62,.13)*lights*reef*(pulse+.035);
}
