shader_type spatial;
render_mode cull_disabled;
instance uniform float release = 0.0;
instance uniform vec3 motion = vec3(0.0);
instance uniform float press = 0.0;

// CUSTOM0 contains the parked position on the same chair. Both ends stay
// anchored as the two halves part and retract to the shoulder reels.
void vertex() {
	vec3 fast = VERTEX + motion*UV2.y;
	if (UV2.x > 2.5) fast.z += 0.008*press;
	VERTEX = mix(fast,CUSTOM0.xyz,release);
}
void fragment() {
	vec3 c = COLOR.rgb;
	float kind = UV2.x;
	float gloss = 0.38;
	if (kind<0.5) {
		float s = abs(UV.x-0.5);
		float edge = smoothstep(0.355,0.386,s)*(1.0-smoothstep(0.439,0.469,s));
		// The thin orange selvedge stays readable after the stitching fades.
		float fade = 1.0-smoothstep(0.16,0.48,fwidth(UV.y));
		float stitch = smoothstep(0.25,0.36,fract(UV.y))*(1.0-smoothstep(0.84,0.95,fract(UV.y)));
		c = mix(c,vec3(0.92,0.29,0.049),edge*0.87);
		c += vec3(0.58,0.49,0.3)*fade*stitch*(1.0-smoothstep(0.006,0.026,abs(s-0.305)));
		float rib = cos(UV.y*12.566)*fade;
		c *= 0.94+rib*0.18;
		gloss = 0.82+rib*0.09;
	} else if (kind>2.5) {
		float ring = 1.0-smoothstep(0.019,0.044,abs(length(UV-0.5)-0.29));
		float dot_mark = 1.0-smoothstep(0.06,0.09,length(UV-0.5));
		c = mix(c,vec3(1.0,0.86,0.55),max(ring,dot_mark)*0.95);
		EMISSION = c*0.16;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = c;
	ROUGHNESS = gloss;
	METALLIC = kind>0.5 && kind<1.5 ? 0.78 : 0.0;
}
