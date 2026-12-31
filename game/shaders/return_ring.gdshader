shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
void fragment() {
	float x=UV.x;
	float p=sin(811.*x)+sin(355.*x)*.71+sin(118.*x)*.57;
	float gaps=smoothstep(.004,.024,abs(x-.673))*smoothstep(.003,.009,abs(x-.338));
	ALBEDO=mix(vec3(.26,.39,.49),vec3(.89,.65,.41),.52+.35*sin(13.*x))*(.72+.19*p);
	ALPHA=(.42+.16*p)*smoothstep(86.,430.,length(VERTEX))*gaps*smoothstep(.0,.08,x)*(1.-smoothstep(.89,1.,x));
}
