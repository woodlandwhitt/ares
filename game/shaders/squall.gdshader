shader_type sky;
render_mode disable_fog;
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform float altitude;
void sky(){
	vec3 d=normalize(EYEDIR);
	vec3 sun=normalize(vec3(-.56,.118,-1.));
	float h=max(d.y,0.);
	float facing=clamp(dot(sun,d),0.,1.);
	vec3 horizon=mix(vec3(.31,.55,.64),vec3(1.32,.58,.27),pow(facing,4.));
	vec3 top=mix(vec3(.018,.137,.24),vec3(.004,.011,.064),altitude);
	vec3 c=mix(horizon,top,1.-exp(-h*4.5));
	// The same band of ice visible in orbit, now edge on.
	float plane=abs(dot(d,normalize(vec3(.25,1.,.47))));
	float ice=(1.-smoothstep(.035,.041,plane))*(.62+.26*sin(plane*570.)+.12*cos(plane*1480.));
	c+=vec3(.31,.45,.63)*ice*smoothstep(.055,.35,h);
	vec2 uv=d.xz/(h+.059)*.052;
	vec2 wind=vec2(clock*.001,0.);
	float mass=texture(vapour,uv+wind+vec2(.3,.6)).r*.64+texture(vapour,uv*2.51-wind).r*.36;
	float edge=smoothstep(.041,.32,mass);
	vec3 clouds=mix(vec3(1.2,.84,.61),vec3(.092,.173,.26),smoothstep(.055,.51,mass));
	c=mix(c,clouds,edge*smoothstep(.012,.16,h)*.88);
	c+=vec3(1.,.54,.25)*(pow(facing,26.)*.49+pow(facing,510.)*1.6+smoothstep(.99945,.99961,facing)*5.)*(1.-.57*edge);
	COLOR=mix(vec3(.11,.24,.28),c,smoothstep(-.14,.003,d.y));
}
