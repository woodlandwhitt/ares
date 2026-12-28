shader_type spatial;
render_mode unshaded;
global uniform float fine;
uniform float channel = 0.0;
uniform float origin_y = 400.0;
uniform bool redacted = false;
uniform float delay = 0.46;

// One secondary ray per glass pixel in room coordinates. Test the nearest
// ceiling tube or back-wall aperture, then the red recording globe in front.
vec3 trace_room(vec3 o, vec3 d) {
	float nearest = 50.0;
	vec3 light = vec3(0.0);
	if (d.y > 0.001) {
		float t = (4.13-o.y)/d.y;
		vec2 hit = (o + d*t).xz;
		float tube = abs(hit.x - clamp(round(hit.x/3.2),-1.,1.)*3.2);
		if (tube < 1.2 && abs(hit.y-3.4)<0.16) {
			nearest = t;
			light = vec3(0.40,0.59,0.63);
		}
	}
	if (d.z > 0.001) {
		float t = (8.93-o.z)/d.z;
		vec2 hit = (o+d*t).xy;
		if (t<nearest && abs(hit.x)<3.8 && abs(hit.y-2.28)<0.54 && abs(hit.x)>0.055) {
			nearest = t;
			light = vec3(0.12,0.056,0.021);
		}
	}
	vec3 v = o-vec3(0.,3.32,4.6);
	float b = dot(v,d);
	float det = b*b-dot(v,v)+0.18*0.18;
	if (det>0. && b<0. && -b-sqrt(det)<nearest) {
		light = vec3(0.95,0.065,0.012);
	}
	return light;
}

float trace_pulse(float beat) {
	return 0.16*exp(-pow(abs(beat-0.22)*16.0,2.0))
		-0.17*exp(-pow(abs(beat-0.37)*34.0,2.0))+0.74*exp(-pow(abs(beat-0.41)*42.0,2.0))
		-0.24*exp(-pow(abs(beat-0.46)*30.0,2.0))+0.18*exp(-pow(abs(beat-0.72)*9.0,2.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = p * (1.0 + 0.055 * dot(p,p));
	float beat = fract(q.x*1.36 - TIME*(0.86+channel*0.035)+channel*0.13);
	float height = trace_pulse(beat);
	float delta = abs(q.y + height);
	float stroke = 1.0 - smoothstep(0.012,0.028+min(0.095,fwidth(delta)),delta);
	vec2 grid = abs(fract(q*vec2(8.,5.))-0.5);
	float wire = smoothstep(0.468,0.5,max(grid.x,grid.y));
	vec3 tint = redacted ? vec3(0.94,0.105,0.034) : vec3(0.13,0.92,0.71);
	vec3 screen = tint*(0.033+0.029*wire+stroke+0.23*exp(-19.0*delta));
	if (redacted) {
		float second = abs(q.y - 0.15 + 0.81*trace_pulse(fract(beat+delay)));
		screen += vec3(0.16,0.95,0.68)*(1.0-smoothstep(0.016,0.055,second));
	}
	screen *= (1.0-smoothstep(0.98,1.04,max(abs(q.x),abs(q.y))))*(0.93+0.07*sin(UV.y*380.0));
	if (fine>0.5) {
		vec3 o = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xyz - vec3(0.,origin_y,0.);
		vec3 n = normalize(vec3(p.x*0.34,-p.y*0.35,1.0));
		vec3 d = reflect(normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz),n);
		screen += trace_room(o,d);
	}
	ALBEDO = screen;
}
