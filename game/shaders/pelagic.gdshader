shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D coast : filter_linear_mipmap, repeat_enable;
uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 sun;
uniform float time_;
varying vec3 p;
varying float swell;
void vertex(){
	p = VERTEX;
	swell = .32*sin(dot(p,vec3(.111,.083,.032))+time_*1.2)+.21*cos(dot(p,vec3(.064,-.12,.11))+time_*.92);
	VERTEX += NORMAL*swell;
}
void fragment(){
	vec3 l = normalize((VIEW_MATRIX*vec4(sun,0.)).xyz);
	vec3 base = normalize(p);
	vec3 weight = pow(abs(base),vec3(4.));
	weight /= dot(weight,vec3(1.));
	vec2 t = vec2(.019,.036)*time_;
	// Triplanar swells travel continuously across the poles and the date line.
	vec2 a = texture(ripple,p.yz*.052+t).rg-.5;
	vec2 b = texture(ripple,p.zx*.044-t).rg-.5;
	vec2 c = texture(ripple,p.xy*.037+t.yx).rg-.5;
	vec3 chop = vec3(0.,a)*weight.x+vec3(b.y,0.,b.x)*weight.y+vec3(c,0.)*weight.z;
	float close = 1.-smoothstep(85.,440.,length(VERTEX));
	vec3 n = normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(base+chop*.71*close,0.)).xyz);
	float level = texture(coast,UV*vec2(2.,1.)).r;
	float reef = exp(-abs(level-.822)*65.);
	float lit = dot(NORMAL,l);
	float day = smoothstep(-.27,.71,lit);
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),3.1);
	float spec = max(0.,dot(reflect(-l,n),VIEW));
	vec3 water = mix(vec3(.005,.036,.136),vec3(.012,.27,.34),smoothstep(.54,.87,level)+.22*close*swell);
	water += reef*vec3(.017,.1,.13);
	water += vec3(.48,.8,.97)*smoothstep(.42,.68,swell+length(chop)*.49)*close;
	water *= .23+day*1.04;
	water += (1.-day)*close*vec3(.026,.43,.42)*smoothstep(.33,.67,swell+length(chop)*.53);
	water += mix(vec3(.021,.061,.19),vec3(.29,.7,1.),day)*rim;
	ALBEDO = water+vec3(1.,.72,.51)*(.21*pow(spec,25.)+1.9*pow(spec,194.)+3.6*pow(spec,1280.))*day;
}
