shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D ripple : hint_normal, repeat_enable,filter_linear_mipmap;
uniform float clock;
varying vec3 p;
void vertex(){
	// Stretch only the distant grid. Preserve short waves around the pilings.
	vec2 beyond=max(abs(VERTEX.xz)-vec2(400.),vec2(0.));
	VERTEX.xz+=sign(VERTEX.xz)*beyond*beyond*.046;
	vec2 q=VERTEX.xz;
	VERTEX.y+=.39*sin(q.y*.31+clock*1.4+sin(q.x*.12))+.21*sin(.42*q.x-.23*q.y+clock)+.11*cos(q.y*.92+clock*1.7);
	p=VERTEX;
}
void fragment(){
	vec2 q=p.xz;
	vec2 t=vec2(.019,.036)*clock;
	vec2 a=texture(ripple,q*.037+t).rg+texture(ripple,q.yx*.086-t*.72).gr-1.;
	vec3 n=normalize(vec3(.055*cos(q.x*.42+clock)+a.x*.34,1.,.105*cos(q.y*.31+clock*1.4+sin(.12*q.x))+a.y*.36));
	vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float f=pow(1.-clamp(dot(n,v),0.,1.),4.);
	vec3 r=reflect(-v,n);
	float sun=clamp(dot(r,normalize(vec3(-.56,.118,-1.))),0.,1.);
	vec3 sea=mix(vec3(.004,.044,.077),vec3(.013,.219,.228),.53+.38*sin(q.y*.16+a.x*2.+q.x*.041));
	sea=mix(sea,vec3(.26,.47,.58),f);
	float rim=abs(length(q)-19.);
	float foam=smoothstep(.38,.67,p.y+.48*a.y+.4*(1.-smoothstep(0.,6.,rim)));
	sea+=vec3(.62,.93,.98)*foam*.64;
	sea+=vec3(1.,.52,.22)*(.31*pow(sun,24.)+1.7*pow(sun,164.)+3.1*pow(sun,1670.));
	ALBEDO=sea;
}
