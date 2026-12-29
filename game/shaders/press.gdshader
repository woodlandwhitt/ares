shader_type spatial;
#define PRESS
varying flat float pattern;
varying vec3 local;
uniform bool seated = false;

void vertex() {
	// Keep the same outfit in every shot. The camera operators and the
	// seated journalists share a cut, with different seat heights.
	pattern = fract(float(INSTANCE_ID)*0.618 + 0.32);
	local = VERTEX - (seated ? vec3(0.,1.24,0.05) : vec3(0.,1.69,0.03));
}

// The press is instanced as three static meshes. Anchor these small details
// to the sculpt, so even a reverse angle needs no extra objects or draws.
vec3 dress(vec3 c, float metal, inout float rough) {
	float jacket = (1.0-smoothstep(0.15,0.28,c.r))*(1.0-metal);
	vec3 tone = mix(vec3(0.48,0.76,1.45),vec3(1.33,0.77,0.57),pattern);
	c *= mix(vec3(0.56+0.29*pattern),tone*(0.48+0.48*pattern),jacket);
	vec3 p = vec3(abs(local.x),local.yz);
	float aa = clamp(max(fwidth(local.x),fwidth(local.y)),0.001,0.012);
	if (p.z>0.043 && p.z<0.135 && p.x<0.082 && abs(p.y)<0.073) {
		// Tortoiseshell frames, cool glass and a narrow reflection.
		vec2 q = (p.xy-vec2(0.033,0.002+pattern*0.005))/vec2(0.027,0.019);
		float lens = length(q);
		float bridge = max(p.x-0.019,abs(p.y-0.011)-0.004);
		float frame = min((lens-1.12)*0.021,bridge);
		float mouth = max(p.x-0.022,abs(p.y+0.042+0.12*p.x)-0.0036);
		c = mix(c,vec3(0.046,0.009,0.008),1.0-smoothstep(-aa,aa,mouth));
		c = mix(c,vec3(0.024,0.012,0.007),1.0-smoothstep(-aa,aa,frame));
		float glass = 1.0-smoothstep(-aa,aa,(lens-0.84)*0.021);
		float reflection = smoothstep(0.10,0.68,q.y+local.x*5.);
		c = mix(c,vec3(0.012,0.017,0.022)+vec3(0.09,0.13,0.17)*reflection,glass);
		rough = mix(rough,0.18,glass);
	} else if (p.z>0.033 && p.z<0.151 && p.x<0.148 && p.y< -0.19 && p.y> -0.68) {
		float height = p.y+0.52;
		float shirt = smoothstep(-aa,aa,height*0.30-p.x);
		float tie = smoothstep(-aa,aa,0.016+0.005*pattern-p.x);
		vec3 silk = mix(vec3(0.013,0.032,0.063),vec3(0.27,0.041,0.022),pattern);
		c = mix(c,mix(vec3(0.48,0.44,0.36),silk,tie),shirt);
		float badge = max(abs(local.x-0.095)-0.036,abs(p.y+0.38)-0.024);
		vec3 paper = p.y> -0.37 ? silk : vec3(0.53,0.44,0.28);
		c = mix(c,paper,1.0-smoothstep(-aa,aa,badge));
	}
	return c;
}

#include "res://shaders/skin.gdshaderinc"
